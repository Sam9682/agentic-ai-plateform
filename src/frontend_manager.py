"""Nginx configuration manager for dynamic location blocks"""
import os
import re
import glob
import tempfile
import logging
from typing import Optional, Tuple
from urllib.parse import urlparse
import yaml
from .config_postgres import DOMAIN

logger = logging.getLogger(__name__)

# ---------------------------------------------------------------------------
# Traefik dynamic-configuration (Proxy_Manager)
# ---------------------------------------------------------------------------
# The repo/install root. config_postgres.py has no exported path constant
# (PLTF_FOLDER is a folder *name*, not a path), so we derive the project root
# the same way config_postgres does internally: this module lives at
# <root>/src/frontend_manager.py, so two dirnames up is the install root. The root
# docker-compose.yml mounts ``./traefik/dynamic`` into the Traefik container at
# ``/etc/traefik/dynamic``, so the dynamic directory is anchored there.
_INSTALL_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# Per-app Traefik dynamic config directory. In container (docker) mode this is
# the host side of the compose mount ``./traefik/dynamic:/etc/traefik/dynamic``;
# the generated files are written to this host path and seen by the container at
# the mount point. The default matches the repo layout; it can be overridden via
# ``TRAEFIK_DYNAMIC_DIR`` for host-process deployments.
TRAEFIK_DYNAMIC_DIR = os.environ.get(
    "TRAEFIK_DYNAMIC_DIR", os.path.join(_INSTALL_ROOT, "traefik", "dynamic")
)

# Certificate path prefix referenced from the generated TLS dynamic config.
#
# The value depends on how Traefik runs:
#   * container (docker) mode  -> the path *inside* the Traefik container. The
#     root docker-compose.yml mounts the host ``./ssl`` directory read-only at
#     ``/etc/traefik/ssl``, so certFile/keyFile are anchored there.
#   * host-process (locally) mode -> Traefik runs as a native Linux process and
#     reads the certificates directly from the host ``ssl/`` directory, so the
#     paths must be real host paths.
#
# deployControlPlan.sh exports ``TRAEFIK_SSL_DIR`` to the host ``ssl/`` directory
# when starting Traefik as a host process; the default preserves the container
# path so docker-mode behaviour is unchanged.
TRAEFIK_SSL_DIR = os.environ.get("TRAEFIK_SSL_DIR", "/etc/traefik/ssl")

# Carried-forward proxy timeouts (previously nginx proxy_connect_timeout 30s /
# proxy_read_timeout 60s). Applied via a shared serversTransport.
_DIAL_TIMEOUT = "30s"
_RESPONSE_HEADER_TIMEOUT = "60s"
_SERVERS_TRANSPORT = "app-transport"


def _prefix_path(user_name: str, app_name: str) -> str:
    """Return the Prefix_Path ``/{user}/{app}`` (no trailing slash in the rule)."""
    return f"/{user_name}/{app_name}"


def _router_name(user_name: str, app_name: str) -> str:
    """Return the Traefik router/service identifier ``{user}-{app}``."""
    return f"{user_name}-{app_name}"


def _backend_http_port(user_appli_url: str) -> int:
    """Return the internal container HTTP port known at deploy time.

    The port is derived from the stored application URL, never scraped from a
    running container (no ``docker ps``). Application URLs are stored using the
    HTTPS scheme/port (the first entry of each HTTP/HTTPS port pair); the HTTP
    port is always one above it (``HTTPS_PORT = base + 0``, ``HTTP_PORT =
    base + 1``). When the URL carries no port we fall back to the conventional
    plain-HTTP port 80.
    """
    _host, port = _host_and_port_from_url(user_appli_url)
    if port is None:
        return 80
    return port + 1 if port > 0 else port


def _route_file_path(user_name: str, app_name: str) -> str:
    """Return the per-app Traefik dynamic config file path."""
    return os.path.join(TRAEFIK_DYNAMIC_DIR, f"app-{user_name}-{app_name}.yml")


def _host_rule(domain: str) -> str:
    """Return a Traefik host matcher for one or several comma-separated domains.

    ``DOMAIN`` may hold several domains (e.g. ``"a.fr, b.com"``). A single
    domain yields ``Host(`a.fr`)``; several yield ``Host(`a.fr`) || Host(`b.com`)``.
    Passing the raw comma-separated string to ``Host()`` is invalid for Traefik.
    """
    domains = [d.strip() for d in (domain or "").split(",") if d.strip()]
    return " || ".join(f"Host(`{d}`)" for d in domains)


# ---------------------------------------------------------------------------
# OAuth discovery routing (RFC 9728 / RFC 8414)
# ---------------------------------------------------------------------------
# An application that exposes a protected MCP endpoint at
# ``/{user}/{app}/mcp`` is discovered by clients at the *domain root*:
#
#   /.well-known/oauth-protected-resource/{user}/{app}/mcp   (RFC 9728)
#   /.well-known/oauth-authorization-server                  (RFC 8414)
#
# Those paths sit outside ``/{user}/{app}``, so without a dedicated router the
# control-plane catch-all (Flask) answers 404. Every registered application
# therefore gets one extra router for its own resource-metadata subtree. It
# reuses the app's service and does NOT strip the path, because the app
# publishes the metadata at the full well-known path. Nothing here is built
# from the request: the routers are generated only from deployment-registry
# rows, so an unknown identifier matches no router and still falls through to
# the control plane (404), and the upstream can never be chosen by a client.
#
# The authorization server metadata is a single, domain-wide document (the
# issuer is the site origin). The registered application that hosts it is named
# by ``OAUTH_AUTHORIZATION_SERVER_APP`` (``user/app``); unset disables the route.
_PRM_WELL_KNOWN = "/.well-known/oauth-protected-resource"
_AS_WELL_KNOWN = "/.well-known/oauth-authorization-server"
# Discovery documents are read-only. Anything else is left to the control plane.
_DISCOVERY_METHODS = ("GET", "HEAD", "OPTIONS")
# Identifiers are interpolated into Traefik rule strings (backtick-quoted), so
# they must be a plain path segment: no backticks, slashes, quotes or spaces.
_SAFE_IDENTIFIER = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._-]{0,127}$")


def _is_safe_identifier(value: str) -> bool:
    return isinstance(value, str) and bool(_SAFE_IDENTIFIER.match(value)) and ".." not in value


def _authorization_server_app() -> Optional[Tuple[str, str]]:
    """Return ``(user, app)`` hosting the authorization server metadata, if configured."""
    raw = (os.environ.get("OAUTH_AUTHORIZATION_SERVER_APP") or "").strip().strip("/")
    if not raw:
        return None
    parts = raw.split("/")
    if len(parts) != 2 or not all(_is_safe_identifier(p) for p in parts):
        logger.error("Ignoring invalid OAUTH_AUTHORIZATION_SERVER_APP %r (expected 'user/app')", raw)
        return None
    return parts[0], parts[1]


def _discovery_method_rule() -> str:
    return "(" + " || ".join(f"Method(`{m}`)" for m in _DISCOVERY_METHODS) + ")"


def _build_discovery_routers(user_name: str, app_name: str, host_rule: str) -> dict:
    """Return the OAuth discovery routers for one application (may be empty)."""
    if not (_is_safe_identifier(user_name) and _is_safe_identifier(app_name)):
        logger.error("Skipping OAuth discovery routes for unsafe identifier %r/%r",
                     user_name, app_name)
        return {}
    name = _router_name(user_name, app_name)
    base = f"{_PRM_WELL_KNOWN}{_prefix_path(user_name, app_name)}"
    methods = _discovery_method_rule()
    # Path() + PathPrefix(base + "/") so that /admin/ai-haccp-other can never match.
    routers = {
        f"{name}-oauth-prm": {
            "rule": (f"{host_rule} && (Path(`{base}`) || PathPrefix(`{base}/`)) && {methods}"),
            "entryPoints": ["websecure"],
            "service": name,
            "tls": {},
        },
        # RFC 8414 section 3.1: an application whose issuer is its own prefix
        # (https://host/{user}/{app}) is discovered at
        # /.well-known/oauth-authorization-server/{user}/{app}. Exact Path() only,
        # so several applications can each run their own authorization server.
        f"{name}-oauth-as-path": {
            "rule": (f"{host_rule} && Path(`{_AS_WELL_KNOWN}{_prefix_path(user_name, app_name)}`)"
                     f" && {methods}"),
            "entryPoints": ["websecure"],
            "service": name,
            "tls": {},
        },
    }
    if _authorization_server_app() == (user_name, app_name):
        routers[f"{name}-oauth-as"] = {
            "rule": f"{host_rule} && Path(`{_AS_WELL_KNOWN}`) && {methods}",
            "entryPoints": ["websecure"],
            "service": name,
            "tls": {},
        }
    return routers


def _build_route_config(user_name: str, app_name: str, backend_host: str,
                        backend_port: int, domain: str) -> dict:
    """Build the Traefik dynamic-config dict for one application route.

    Produces a router (``Host(<domain>) && PathPrefix(/{user}/{app})`` on the
    ``websecure`` entrypoint with TLS enabled), a ``stripPrefix`` middleware for
    the Prefix_Path, a service whose load balancer points at
    ``http://<host>:<port>`` through the shared ``app-transport``, and that
    transport's carried-forward forwarding timeouts.
    """
    name = _router_name(user_name, app_name)
    prefix = _prefix_path(user_name, app_name)
    strip_mw = f"{name}-strip"
    host_rule = _host_rule(domain)
    if "||" in host_rule:
        host_rule = f"({host_rule})"

    routers = {
        name: {
            "rule": f"{host_rule} && PathPrefix(`{prefix}`)",
            "entryPoints": ["websecure"],
            "service": name,
            "middlewares": [strip_mw],
            "tls": {},
        }
    }
    routers.update(_build_discovery_routers(user_name, app_name, host_rule))

    return {
        "http": {
            "routers": routers,
            "middlewares": {
                strip_mw: {
                    "stripPrefix": {
                        "prefixes": [prefix],
                    }
                }
            },
            "services": {
                name: {
                    "loadBalancer": {
                        "serversTransport": _SERVERS_TRANSPORT,
                        "servers": [
                            {"url": f"http://{backend_host}:{backend_port}"}
                        ],
                    }
                }
            },
            "serversTransports": {
                _SERVERS_TRANSPORT: {
                    "forwardingTimeouts": {
                        "dialTimeout": _DIAL_TIMEOUT,
                        "responseHeaderTimeout": _RESPONSE_HEADER_TIMEOUT,
                    }
                }
            },
        }
    }


def _write_route_file(path: str, config: dict) -> bool:
    """Atomically write a Traefik dynamic-config dict to ``path`` as YAML.

    The config is serialized with ``yaml.safe_dump`` into a temp file in the
    same directory, flushed and ``fsync``-ed, then ``os.replace``-d onto the
    target so Traefik's file watcher never reads a half-written file (the
    rename is atomic on POSIX). The ``TRAEFIK_DYNAMIC_DIR`` is created if it
    does not exist. On any failure the temp file is removed and ``False`` is
    returned; ``True`` is returned on success.

    This mirrors the temp-file-then-``os.replace`` discipline used by
    ``src/configuration_writer.py`` and the retired ``write_nginx_config``.
    """
    tmp_path = None
    try:
        target_dir = os.path.dirname(path) or "."
        os.makedirs(target_dir, exist_ok=True)

        content = yaml.safe_dump(config, default_flow_style=False, sort_keys=False)

        fd, tmp_path = tempfile.mkstemp(
            dir=target_dir,
            prefix=f".{os.path.basename(path)}.",
            suffix=".tmp",
        )
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(content)
            f.flush()
            os.fsync(f.fileno())

        os.replace(tmp_path, path)
        return True
    except Exception as e:
        logger.error("Failed to write Traefik route file %s: %s", path, e)
        if tmp_path and os.path.exists(tmp_path):
            try:
                os.remove(tmp_path)
            except OSError:
                pass
        return False


def _delete_route_file(path: str) -> bool:
    """Delete a per-app Traefik route file.

    A missing file is treated as success (idempotent removal), so rollback and
    teardown can call this best-effort. Returns ``True`` on successful deletion
    or when the file was already absent; returns ``False`` only on an actual
    deletion error.
    """
    try:
        os.remove(path)
        return True
    except FileNotFoundError:
        return True
    except Exception as e:
        logger.error("Failed to delete Traefik route file %s: %s", path, e)
        return False


def _parse_single_host_url(user_appli_url: str):
    """Parse a stored application URL, keeping only the first domain.

    Stored URLs may embed the multi-valued platform ``DOMAIN`` (e.g.
    ``https://a.fr, b.com/admin/app``). A backend URL can only name one host,
    so everything after the first comma in the authority is dropped.
    """
    raw = user_appli_url.strip().rstrip('/')
    scheme, sep, rest = raw.partition("://")
    if not sep:
        scheme, rest = "https", raw
    authority, slash, path = rest.partition("/")
    if "," in authority:
        # "a.fr, b.com:6232" -> keep "a.fr", but preserve a trailing port.
        first, _, tail = authority.partition(",")
        port = tail.rsplit(":", 1)[1] if ":" in tail else ""
        authority = f"{first.strip()}:{port.strip()}" if port.strip().isdigit() else first.strip()
    return urlparse(f"{scheme}://{authority}{slash}{path}")


def _host_from_url(user_appli_url: str) -> Optional[str]:
    """Extract the hostname from a stored application URL."""
    if not user_appli_url:
        return None
    try:
        return _parse_single_host_url(user_appli_url).hostname
    except ValueError:
        return None


def _host_and_port_from_url(user_appli_url: str) -> Tuple[Optional[str], Optional[int]]:
    """Extract (hostname, port) from a stored application URL."""
    if not user_appli_url:
        return (None, None)
    try:
        parsed = _parse_single_host_url(user_appli_url)
        return (parsed.hostname, parsed.port)
    except ValueError:
        return (None, None)


def insert_location_block(user_name: str, app_name: str, deployment_url: str,
                          user_appli_url: str, backend_port: Optional[int] = None) -> bool:
    """Apply an application's Traefik route (file provider).

    Derives the Prefix_Path, the backend host/port, and the platform domain,
    builds the Traefik dynamic-config dict via :func:`_build_route_config`, and
    writes it atomically to ``traefik/dynamic/app-{user}-{app}.yml``. Traefik's
    file watcher hot-applies the change; there is no validation/reload step.

    The backend host is the app container's network alias on
    ``swautomorph-shared`` (the hostname carried by ``user_appli_url``). The
    backend port is the authoritative ``user_applications.http_port`` recorded
    at deploy time and passed in as ``backend_port``; it is never scraped from
    ``docker ps``. When ``backend_port`` is omitted (legacy callers) it falls
    back to :func:`_backend_http_port`, which derives it from the URL. The
    router ``Host(...)`` rule uses the platform ``DOMAIN``.

    Returns ``True`` on success. Any exception is caught, logged, and converted
    to ``False`` so callers run their existing rollback handling (Req 8.6).
    """
    try:
        backend_host = _host_from_url(user_appli_url)
        if not backend_host:
            logger.error(
                "Cannot insert Traefik route for %s/%s: no host in URL '%s'",
                user_name, app_name, user_appli_url,
            )
            return False

        if backend_port is None:
            backend_port = _backend_http_port(user_appli_url)

        config = _build_route_config(
            user_name, app_name, backend_host, backend_port, DOMAIN
        )

        return _write_route_file(_route_file_path(user_name, app_name), config)

    except Exception as e:
        logger.error(f"Failed to insert Traefik route: {e}")
        return False

def remove_location_block(user_name: str, app_name: str) -> bool:
    """Remove an application's Traefik route (file provider).

    Deletes the per-app dynamic config file
    ``traefik/dynamic/app-{user}-{app}.yml``. A missing file is treated as
    success (idempotent removal) so rollback/teardown can call this
    best-effort. Returns ``True`` on success, ``False`` on an actual deletion
    error. Any unexpected exception is caught, logged, and converted to
    ``False`` so callers run their existing rollback handling (Req 8.6).
    """
    try:
        return _delete_route_file(_route_file_path(user_name, app_name))

    except Exception as e:
        logger.error(f"Failed to remove Traefik route: {e}")
        return False

def sync_all_locations(db_manager) -> bool:
    """Reconcile the Traefik dynamic directory to exactly match the database.

    Queries every ``user_applications`` row that carries a non-empty URL and,
    for each, writes/overwrites the per-app route file
    ``traefik/dynamic/app-{user}-{app}.yml`` (via :func:`insert_location_block`,
    which builds the route config). Any existing ``app-*.yml`` file that no
    longer corresponds to a current DB app is deleted so the directory matches
    the database exactly; ``tls.yml`` and ``secondary-domains.yml`` are never
    touched.

    The backend port for each route is the row's ``http_port`` column — the
    authoritative deploy-time contract — not a value derived from the URL. This
    is essential because the fleet mixes two port layouts (some apps publish
    ``http = https + 1``, others ``http = https - 1``) and path-based apps carry
    no port in their URL at all; only the DB column is correct for every app.

    Per-app failures are isolated: a single bad app is logged and skipped, the
    remaining apps are still reconciled, and the function returns ``False`` if
    any app failed (otherwise ``True``). No ``docker ps`` discovery or DB
    rewrite is performed.

    Running this twice against the same database is idempotent: the second run
    produces the same directory contents.
    """
    try:
        # Fetch the URL (for the backend host) and the authoritative backend
        # HTTP port recorded at deploy time.
        apps = db_manager.execute_query("""
            SELECT u.username, a.name, ua.url, ua.http_port
            FROM user_applications ua
            JOIN applications a ON ua.application_id = a.id
            JOIN users u ON ua.user_id = u.id
            WHERE ua.url IS NOT NULL AND ua.url != ''
        """, fetch_all=True) or []

        all_ok = True

        # Always (re)write the control-plane route so the bare domain resolves
        # to the Flask control plane. Without it, requests to ``https://<domain>/``
        # match no router and Traefik returns "404 page not found". This file is
        # named ``control-plane.yml`` (not ``app-*.yml``) so the stale-file
        # cleanup below never removes it.
        if not write_control_plane_config():
            logger.error("Failed to sync Traefik control-plane route")
            all_ok = False

        # Desired set of per-app route files (one per DB app). Write/overwrite
        # each one; isolate per-app failures so a single bad app does not abort
        # the whole reconciliation.
        desired_files = set()
        for app in apps:
            try:
                user_name, app_name, url, http_port = app
                desired_files.add(_route_file_path(user_name, app_name))
                if not insert_location_block(
                    user_name, app_name, url, url, backend_port=http_port
                ):
                    logger.error(
                        "Failed to sync Traefik route for %s/%s", user_name, app_name
                    )
                    all_ok = False
            except Exception as e:
                logger.error("Failed to sync Traefik route for app %r: %s", app, e)
                all_ok = False

        # Reconcile removals: delete any per-app route file that no longer maps
        # to a DB app. Only ``app-*.yml`` files are considered; tls.yml and
        # secondary-domains.yml are left untouched.
        try:
            existing_files = glob.glob(os.path.join(TRAEFIK_DYNAMIC_DIR, "app-*.yml"))
        except Exception as e:
            logger.error("Failed to list Traefik dynamic directory: %s", e)
            existing_files = []

        for path in existing_files:
            if path in desired_files:
                continue
            if not _delete_route_file(path):
                logger.error("Failed to delete stale Traefik route file %s", path)
                all_ok = False

        return all_ok

    except Exception as e:
        logger.error(f"Failed to sync Traefik routes: {e}")
        return False


# ---------------------------------------------------------------------------
# Control-plane routing (Proxy_Manager, file provider)
# ---------------------------------------------------------------------------
# The platform's own Flask control plane (dashboard, /api, /register, /login,
# static assets, ...) runs as a host process behind gunicorn, bound to
# ``127.0.0.1:5000`` (see gunicorn.conf.py). Unlike deployed user applications
# it is NOT a container on ``swautomorph-shared`` and has no per-app route file,
# so without a dedicated router a request to the bare domain (e.g.
# ``https://<domain>/``) matches nothing and Traefik answers "404 page not
# found".
#
# This router matches ``Host(<DOMAIN>)`` with no path constraint and forwards
# everything to the control plane. Traefik ranks router priority by rule length,
# so the per-app ``Host(...) && PathPrefix(/{user}/{app})`` routers are always
# preferred for their own paths; this bare-Host router only catches the
# remaining traffic (the dashboard, API, auth and static routes). The backend
# host/port are overridable via ``CONTROL_PLANE_HOST`` / ``CONTROL_PLANE_PORT``
# for non-default deployments.

CONTROL_PLANE_HOST = os.environ.get("CONTROL_PLANE_HOST", "127.0.0.1")
CONTROL_PLANE_PORT = int(os.environ.get("CONTROL_PLANE_PORT", "5000"))

# Fixed, deterministic router/service identifier so the file is overwritten
# idempotently on every sync.
_CONTROL_PLANE_NAME = "control-plane"


def _control_plane_file_path() -> str:
    """Return the path of the control-plane Traefik dynamic config file."""
    return os.path.join(TRAEFIK_DYNAMIC_DIR, "control-plane.yml")


def build_control_plane_config(domain: str, host: str = None, port: int = None) -> dict:
    """Build the Traefik dynamic-config dict for the control-plane route.

    Produces a single router matching ``Host(<domain>)`` (no PathPrefix) on the
    ``websecure`` entrypoint with TLS enabled, and a service whose load balancer
    points at ``http://<host>:<port>`` (the gunicorn control plane). The bare
    ``Host`` rule is intentionally shorter than the per-app
    ``Host && PathPrefix`` rules so Traefik's length-based priority keeps app
    routes ahead of the control-plane catch-all.
    
    Supports comma-separated domains (e.g., "partipolia.fr, agentic-ai-plateform.com")
    by converting them to Traefik's OR syntax: Host(`domain1`) || Host(`domain2`)
    """
    backend_host = host or CONTROL_PLANE_HOST
    backend_port = port or CONTROL_PLANE_PORT
    name = _CONTROL_PLANE_NAME
    
    # Parse comma-separated domains and build Traefik OR rule
    domains = [d.strip() for d in domain.split(",") if d.strip()]
    if len(domains) == 1:
        host_rule = f"Host(`{domains[0]}`)"
    else:
        host_rule = " || ".join(f"Host(`{d}`)" for d in domains)

    return {
        "http": {
            "routers": {
                name: {
                    "rule": host_rule,
                    "entryPoints": ["websecure"],
                    "service": name,
                    "tls": {},
                }
            },
            "services": {
                name: {
                    "loadBalancer": {
                        "servers": [
                            {"url": f"http://{backend_host}:{backend_port}"}
                        ],
                    }
                }
            },
        }
    }


def write_control_plane_config(domain: str = None, host: str = None,
                               port: int = None, path: str = None) -> bool:
    """Render the control-plane route to ``traefik/dynamic/control-plane.yml``.

    When ``domain`` is omitted the platform ``DOMAIN`` is used. Writes the
    config atomically (temp file + ``os.replace``) via the shared route-file
    writer so Traefik's file watcher never sees a half-written file. Returns
    ``True`` on success, ``False`` on any failure (logged), matching the
    Proxy_Manager error-handling contract.
    """
    target = path or _control_plane_file_path()
    try:
        config = build_control_plane_config(domain or DOMAIN, host, port)
        return _write_route_file(target, config)
    except Exception as e:
        logger.error("Failed to write control-plane config to %s: %s", target, e)
        return False


# ---------------------------------------------------------------------------
# SECONDARY_DOMAINS multi-domain routing (Proxy_Manager, file provider)
# ---------------------------------------------------------------------------
# ``SECONDARY_DOMAINS`` is a comma-separated list of ``domain:server_names:
# proxy_pass`` entries (the existing deploy.ini format; see
# deployControlPlan.sh which parses it with ``IFS=':'``). ``server_names`` is a
# space-separated list within its field. Each entry maps to exactly one Traefik
# router (``Host(...)`` over the server names, on both the ``web`` and
# ``websecure`` entrypoints, with TLS enabled and an HTTP->HTTPS redirect
# middleware on the web router) and exactly one service whose load-balancer
# backend is the entry's ``proxy_pass`` URL. The whole config is rendered to
# ``traefik/dynamic/secondary-domains.yml`` via the file provider.

# Name of the shared HTTP->HTTPS redirect middleware applied on the web router.
_REDIRECT_MIDDLEWARE = "secondary-redirect-to-https"


def _secondary_router_name(domain: str) -> str:
    """Return a deterministic, Traefik-safe router/service id for a domain.

    Traefik router and service names may not contain dots or other separators
    used in rule syntax, so the domain's dots are turned into dashes and the
    result is prefixed with ``secondary-`` (matching the design example
    ``secondary-hypervisia-fr``).
    """
    safe = re.sub(r"[^A-Za-z0-9-]", "-", domain.strip().lower())
    safe = re.sub(r"-+", "-", safe).strip("-")
    return f"secondary-{safe}"


def parse_secondary_domains(raw: Optional[str]) -> list:
    """Parse the ``SECONDARY_DOMAINS`` string into structured entries.

    The format is a comma-separated list of ``domain:server_names:proxy_pass``
    entries where ``server_names`` is a space-separated list within its field,
    e.g. ``hypervisia.fr:hypervisia.fr www.hypervisia.fr:https://softfluid.fr:6137``.

    Note the ``proxy_pass`` value itself commonly contains a colon (scheme and
    port), so only the first two ``:`` separators delimit the fields; the
    remainder is the ``proxy_pass`` value.

    Returns a list of ``(domain, [server_names], proxy_pass)`` tuples. Blank or
    malformed entries (missing a domain, server names, or proxy_pass) are
    skipped so a partially filled config never yields a broken router.
    """
    if not raw or not raw.strip():
        return []

    entries = []
    for chunk in raw.split(","):
        chunk = chunk.strip()
        if not chunk:
            continue
        # Split into at most 3 fields: proxy_pass keeps its own ":".
        parts = chunk.split(":", 2)
        if len(parts) < 3:
            logger.warning(
                "Skipping malformed SECONDARY_DOMAINS entry (expected "
                "'domain:server_names:proxy_pass'): %r", chunk
            )
            continue
        domain = parts[0].strip()
        server_names = [s for s in parts[1].split() if s]
        proxy_pass = parts[2].strip()
        if not domain or not server_names or not proxy_pass:
            logger.warning(
                "Skipping incomplete SECONDARY_DOMAINS entry: %r", chunk
            )
            continue
        entries.append((domain, server_names, proxy_pass))
    return entries


def build_secondary_domains_config(entries: list) -> dict:
    """Build the Traefik dynamic-config dict for the secondary domains.

    ``entries`` is a list of ``(domain, [server_names], proxy_pass)`` tuples as
    returned by :func:`parse_secondary_domains`. Each entry yields exactly one
    router and one service:

    * router: ``Host(`name1`, `name2`, ...)`` over the entry's server names,
      attached to both the ``web`` and ``websecure`` entrypoints, ``tls: {}``,
      with the shared HTTP->HTTPS redirect middleware applied so plain-HTTP
      requests are upgraded (mirroring the previous nginx ``return 301`` block);
    * service: a ``loadBalancer`` whose single server url is the entry's
      ``proxy_pass`` value.

    The redirect middleware is declared once and shared by all routers. When
    ``entries`` is empty an empty ``http`` config is returned so the file
    provider has nothing to route.
    """
    routers: dict = {}
    services: dict = {}

    for domain, server_names, proxy_pass in entries:
        name = _secondary_router_name(domain)
        host_list = ", ".join(f"`{sn}`" for sn in server_names)
        routers[name] = {
            "rule": f"Host({host_list})",
            "entryPoints": ["web", "websecure"],
            "service": name,
            "middlewares": [_REDIRECT_MIDDLEWARE],
            "tls": {},
        }
        services[name] = {
            "loadBalancer": {
                "servers": [
                    {"url": proxy_pass}
                ]
            }
        }

    http: dict = {}

    # Only declare routers/services/middlewares when there is at least one
    # entry. Traefik's file provider rejects a document that declares
    # ``http.routers``/``http.services`` as empty maps ("routers cannot be a
    # standalone element"), so an empty config must omit these keys entirely.
    if routers:
        http["routers"] = routers
        http["services"] = services
        http["middlewares"] = {
            _REDIRECT_MIDDLEWARE: {
                "redirectScheme": {
                    "scheme": "https",
                    "permanent": True,
                }
            }
        }

    return {"http": http}


def _secondary_domains_file_path() -> str:
    """Return the path of the rendered secondary-domains dynamic config file."""
    return os.path.join(TRAEFIK_DYNAMIC_DIR, "secondary-domains.yml")


def write_secondary_domains_config(raw: Optional[str], path: Optional[str] = None) -> bool:
    """Render the ``SECONDARY_DOMAINS`` config to the dynamic config file.

    Parses ``raw`` (the ``SECONDARY_DOMAINS`` string), builds the router/service
    config, and writes it to ``traefik/dynamic/secondary-domains.yml`` (or the
    supplied ``path``). The atomic route-file writer ``_write_route_file`` is
    reused when present; otherwise the write is performed atomically here. Any
    failure is caught, logged, and reported as ``False`` so provisioning can
    react, matching the Proxy_Manager error-handling contract.
    """
    target = path or _secondary_domains_file_path()
    try:
        entries = parse_secondary_domains(raw)

        # No secondary domains: Traefik's file provider rejects an empty/standalone
        # document (both an empty ``http`` map and empty ``routers`` map raise
        # "cannot be a standalone element"). The correct representation of "no
        # secondary routes" is therefore the *absence* of the file, so remove it
        # idempotently and report success.
        if not entries:
            try:
                os.remove(target)
            except FileNotFoundError:
                pass
            return True

        config = build_secondary_domains_config(entries)

        writer = globals().get("_write_route_file")
        if callable(writer):
            return bool(writer(target, config))

        # Fallback atomic write (temp file + os.replace) when the shared
        # route-file writer is not available.
        import yaml  # local import: only needed for the fallback path
        os.makedirs(os.path.dirname(target), exist_ok=True)
        tmp_path = f"{target}.tmp"
        try:
            with open(tmp_path, "w") as f:
                yaml.safe_dump(config, f, default_flow_style=False, sort_keys=False)
            os.replace(tmp_path, target)
            return True
        except Exception:
            if os.path.exists(tmp_path):
                try:
                    os.remove(tmp_path)
                except OSError:
                    pass
            raise
    except Exception as e:
        logger.error("Failed to write secondary-domains config to %s: %s", target, e)
        return False


# ---------------------------------------------------------------------------
# TLS dynamic configuration (Traefik file provider)
# ---------------------------------------------------------------------------
# Traefik terminates HTTPS using the existing certificate pairs stored under
# ``ssl/<domain>/``. Rather than re-issuing certificates, the file provider is
# pointed at a single ``tls.yml`` listing one ``tls.certificates`` entry per
# configured domain (the primary ``DOMAIN`` plus each ``SECONDARY_DOMAINS``
# entry). Routers that declare ``tls: {}`` pick the matching certificate by SNI
# from the default store. See design "TLS via the file provider".


def _secondary_domains() -> list:
    """Return the domain portion of each ``SECONDARY_DOMAINS`` entry.

    ``SECONDARY_DOMAINS`` is a comma-separated list of
    ``domain:server_names:proxy_pass`` entries (the existing ``deploy.ini``
    format). For TLS only the first colon-field (the ``domain``, which names the
    ``ssl/<domain>/`` certificate directory) is needed; ``server_names`` and
    ``proxy_pass`` are ignored here. The value is read from ``deploy.ini`` the
    same way ``config_postgres`` reads its other settings, so the TLS config
    tracks the deploy configuration without requiring a new exported constant.

    Returns an ordered list of domain names with blanks skipped. An unreadable
    or unset ``SECONDARY_DOMAINS`` yields an empty list.
    """
    raw = None
    try:
        base_dir = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        config_path = os.path.join(base_dir, "conf", "deploy.ini")
        with open(config_path, "r") as f:
            for line in f:
                if line.strip().startswith("SECONDARY_DOMAINS"):
                    raw = line.split("=", 1)[1].strip().strip("'\"")
                    break
    except Exception as e:  # pragma: no cover - environment dependent
        logger.warning("Could not read SECONDARY_DOMAINS from deploy.ini: %s", e)
        return []

    if not raw:
        return []

    domains = []
    for entry in raw.split(","):
        entry = entry.strip()
        if not entry:
            continue
        # The domain is the first colon-field. ``proxy_pass`` may itself contain
        # colons (e.g. ``https://host:6137``) but that is past the first split.
        domain = entry.split(":", 1)[0].strip()
        if domain:
            domains.append(domain)
    return domains


def _parse_primary_domains(raw: Optional[str]) -> list:
    """Parse the primary DOMAIN config into a list of individual domains.
    
    DOMAIN can be a comma-separated list (e.g., "partipolia.fr, agentic-ai-plateform.com").
    Returns an ordered list of domain names with blanks skipped.
    An unset or empty DOMAIN yields an empty list.
    """
    if not raw:
        return []
    
    domains = []
    for entry in raw.split(","):
        entry = entry.strip()
        if entry:
            domains.append(entry)
    return domains



def _configured_domains() -> list:
    """Return every domain that needs a TLS certificate entry.

    The primary ``DOMAIN`` (parsed as comma-separated values) first, then each
    ``SECONDARY_DOMAINS`` domain, with duplicates removed while preserving order.
    """
    ordered = []
    # Parse primary DOMAIN as comma-separated list
    primary_domains = _parse_primary_domains(DOMAIN)
    for domain in [*primary_domains, *_secondary_domains()]:
        if domain and domain not in ordered:
            ordered.append(domain)
    return ordered


def build_tls_config(domains) -> dict:
    """Build the Traefik TLS dynamic-config dict for the given domains.

    For each domain, emit a ``tls.certificates`` entry referencing the existing
    certificate pair inside the Traefik container
    (``/etc/traefik/ssl/<domain>/fullchain_domain.crt`` and
    ``/etc/traefik/ssl/<domain>/privateKey_domain.key``). A default store is
    declared so routers using ``tls: {}`` resolve certificates by SNI.

    Duplicate domains are collapsed while preserving first-seen order so the
    output has exactly one certificate entry per domain.
    """
    seen = []
    certificates = []
    for domain in domains:
        if not domain or domain in seen:
            continue
        seen.append(domain)
        certificates.append({
            "certFile": f"{TRAEFIK_SSL_DIR}/{domain}/fullchain_domain.crt",
            "keyFile": f"{TRAEFIK_SSL_DIR}/{domain}/privateKey_domain.key",
        })

    return {
        "tls": {
            "certificates": certificates,
            "stores": {
                "default": {},
            },
        }
    }


def _has_valid_cert(domain: str) -> bool:
    """Return False when a domain's cert/key files are missing or not PEM.

    Traefik logs ``failed to find any PEM data`` for such entries, so they are
    left out of ``tls.yml`` (Traefik then serves its default certificate for
    that domain). The check is skipped when ``TRAEFIK_SSL_DIR`` is not visible
    from this process (docker mode, where it is a container path).
    """
    if not os.path.isdir(TRAEFIK_SSL_DIR):
        return True
    for fname in ("fullchain_domain.crt", "privateKey_domain.key"):
        path = os.path.join(TRAEFIK_SSL_DIR, domain, fname)
        try:
            with open(path, "r", errors="ignore") as f:
                if "-----BEGIN" not in f.read():
                    raise ValueError("no PEM data")
        except (OSError, ValueError) as e:
            logger.warning("Skipping TLS entry for %s: %s (%s)", domain, path, e)
            return False
    return True


def _tls_file_path() -> str:
    """Return the path of the TLS dynamic config file (``tls.yml``)."""
    return os.path.join(TRAEFIK_DYNAMIC_DIR, "tls.yml")


def _write_yaml_atomic(path: str, config: dict) -> bool:
    """Serialize ``config`` to YAML and write it atomically to ``path``.

    Writes to a temp file in the destination directory then ``os.replace``s it
    into place so Traefik's file watcher never reads a half-written file. On any
    failure the temp file is removed and ``False`` is returned.
    """
    directory = os.path.dirname(path)
    tmp_path = f"{path}.tmp"
    try:
        os.makedirs(directory, exist_ok=True)
        with open(tmp_path, "w") as f:
            yaml.safe_dump(config, f, default_flow_style=False, sort_keys=False)
        os.replace(tmp_path, path)
        return True
    except Exception as e:
        logger.error("Failed to write TLS config to %s: %s", path, e)
        try:
            if os.path.exists(tmp_path):
                os.remove(tmp_path)
        except OSError:
            pass
        return False


def write_tls_config(domains=None) -> bool:
    """Render the TLS dynamic config to ``traefik/dynamic/tls.yml``.

    When ``domains`` is omitted the configured set (primary ``DOMAIN`` plus each
    ``SECONDARY_DOMAINS`` entry) is used. Returns ``True`` on success, ``False``
    on any failure.
    """
    if domains is None:
        domains = _configured_domains()
    domains = [d for d in domains if _has_valid_cert(d)]
    config = build_tls_config(domains)
    return _write_yaml_atomic(_tls_file_path(), config)
