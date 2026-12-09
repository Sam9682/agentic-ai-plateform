"""Agent Control dashboard API (tooling-menu-agent-control, Req 4).

Exposes ``agent_control_bp``: the authenticated Control of Agents data feed
backed by :mod:`src.runtime_monitor`. ``GET /api/agent-control/containers``
returns the discovered-container inventory and classifications as JSON.

Two data paths feed the same serialization/aggregation logic in the
surface-agnostic :mod:`src.agent_control_service` (so the correctness properties
hold regardless of source):

- Default: the stored inventory from ``runtime_containers`` via
  ``runtime_monitor_repository.list_containers()`` -- fast, no SSH
  (Req 4.2, 4.4, 4.5, 4.7).
- ``?live=1``: an on-demand scan across every managed server using the
  collector + classifier, adding one per-server error indicator for each
  unreachable host (Req 4.6).

Authorization converges on the deny-by-default ``role_required("admin")``
decorator from :mod:`src.authz` (phase3-zaf-enforcement R6.1, R6.3, R6.4): it
returns 401 when unauthenticated and 403 for an authenticated non-admin before
the body runs, replacing the legacy magic ``username == 'admin'`` check. No
repository or collector call is made when the request is not authorized.
Messages resolve through a self-contained ``get_text()`` (EN/FR, English
fallback), mirroring ``sandbox_routes.py`` / ``templates_routes.py``.
"""

import logging
import re

from flask import Blueprint, jsonify, request, session

from ..authz import role_required
from ..config_postgres import TRANSLATIONS
from .. import agent_control_service as svc
from ..runtime_monitor import runtime_monitor_repository as repo

logger = logging.getLogger(__name__)

agent_control_bp = Blueprint('agent_control', __name__, url_prefix='/api')


def get_language():
    """Return the session language, defaulting to English."""
    return session.get('language', 'en')


def get_text(key):
    """Resolve a message key for the active language with an English fallback.

    Self-contained helper mirroring the pattern in ``sandbox_routes.py`` /
    ``templates_routes.py`` (reads the language from the session, looks the key
    up in ``TRANSLATIONS`` for that language, falls back to English, then to the
    key itself) so EN/FR is preserved with an English default.
    """
    try:
        lang = get_language()
        return TRANSLATIONS.get(lang, {}).get(key, TRANSLATIONS['en'].get(key, key))
    except (KeyError, AttributeError, TypeError):
        return key


@agent_control_bp.route('/agent-control/containers', methods=['GET'])
@role_required("admin")
def list_containers():
    """Return discovered containers + classifications (Req 4.2, 4.4, 4.5, 4.7).

    Default: stored inventory from ``runtime_containers``. ``?live=1`` runs an
    on-demand scan across managed servers, adding per-server error indicators
    for unreachable hosts (Req 4.6).

    Authorization is enforced by the ``role_required("admin")`` decorator
    (phase3-zaf-enforcement R6.1, R6.3, R6.4): it returns 401 for an
    unauthenticated caller and 403 for an authenticated non-admin before this
    body runs, converging on the shared deny-by-default model and replacing the
    legacy magic ``username == 'admin'`` check.
    """
    live = request.args.get('live') in ('1', 'true', 'yes')
    if not live:
        return jsonify(svc.list_stored(repo)), 200

    # Live scan: lazy imports keep module load light (route-pattern convention).
    from ..database_postgres import db_manager
    from ..runtime_monitor.runtime_collector import collect_server_containers
    from ..runtime_monitor.agent_classifier import classify

    rows = db_manager.execute_query(
        "SELECT id, server_ip, server_name FROM servers "
        "WHERE server_status != 'DISABLED' ORDER BY id",
        fetch_all=True,
    ) or []
    servers = [
        {'id': r[0], 'server_ip': r[1], 'server_name': r[2]} for r in rows
    ]

    # Requester identity. Authorization is enforced by the
    # ``role_required("admin")`` decorator above (R6.1, R6.3, R6.4): the caller
    # is guaranteed to hold the admin role in the resolved tenant, so the legacy
    # magic ``username == 'admin'`` check is removed and admin status derives
    # from the authz decision rather than an inline username comparison.
    viewer_id = session['user_id']
    is_admin = True

    # Owner index: deployments JOIN users (excluding failed/error rows). A DB
    # failure here fails safe to an EMPTY index rather than raising: every
    # container then derives as Unowned, so admins still see all rows and
    # non-admins see none -- never leaking another user's container (Req 5.1,
    # 5.2, 5.3).
    try:
        deployment_rows = db_manager.execute_query(
            "SELECT d.user_id, u.username, d.application_name, d.deployment_path "
            "FROM deployments d JOIN users u ON u.id = d.user_id "
            "WHERE d.status NOT IN ('failed', 'error')",
            fetch_all=True,
        ) or []
        index = svc.build_deployments_index(deployment_rows)
    except Exception as exc:  # fail safe: empty index (Req 5.1, 5.2, 5.3)
        logger.error('Failed to build deployments index: %s', exc)
        index = {"by_slug": {}, "by_path": {}}

    payload = svc.scan_live(
        servers, collect_server_containers, classify,
        owner_for=lambda c: svc.derive_owner(c, index),
    )

    # Admin sees everything unchanged (Unowned + infra, preserving errors).
    # Non-admin keeps only containers they own (Req 4.1, 4.2, 5.1, 5.2, 5.3).
    if not is_admin:
        payload['containers'] = [
            c for c in payload['containers']
            if c.get('owner') and c['owner'].get('user_id') == viewer_id
        ]
    response = jsonify(payload)
    # A live scan must never be served from a browser/proxy cache, otherwise a
    # stopped container keeps showing as "running" after a refresh.
    response.headers['Cache-Control'] = 'no-store, no-cache, must-revalidate, max-age=0'
    response.headers['Pragma'] = 'no-cache'
    return response, 200


# Docker container id or name: hex id, or [a-zA-Z0-9][a-zA-Z0-9_.-]* name.
_CONTAINER_REF_RE = re.compile(r'^[A-Za-z0-9][A-Za-z0-9_.-]{0,254}$')


@agent_control_bp.route('/agent-control/stop', methods=['POST'])
@role_required("admin")
def stop_containers():
    """Stop the given containers on their managed servers (``docker stop``).

    Body: ``{"containers": [{"server_id": <int>, "container_id": "<id|name>"}]}``
    -- typically every container of one application group of the Control of
    Applications page. The server IP is resolved from the ``servers`` table
    (never trusted from the client) and each container is stopped through
    :func:`src.agent_control_service.actuate`.

    Returns 200 when every container stopped, 400 on a malformed body, 502 when
    at least one stop failed (with per-container results).
    """
    return _actuate_containers('stop')


@agent_control_bp.route('/agent-control/start', methods=['POST'])
@role_required("admin")
def start_containers():
    """Start the given containers on their managed servers (``docker start``).

    Same body, validation and responses as :func:`stop_containers`; used by
    the START button of an application in the ``created`` state. Containers
    are started one after another, in the order given, then any that failed
    is retried once: a container that depends on another one of the same
    application (e.g. an nginx in front of the app) can fail while its peer
    is still down.
    """
    return _actuate_containers('start')


def _actuate_containers(action):
    """Shared body of the STOP / START endpoints (``docker <action>``)."""
    verb = 'stop' if action == 'stop' else 'start'
    data = request.get_json(silent=True) or {}
    items = data.get('containers')
    if not isinstance(items, list) or not items:
        return jsonify({'success': False, 'error': f'No containers to {verb}'}), 400

    targets = []
    for item in items:
        if not isinstance(item, dict):
            return jsonify({'success': False, 'error': 'Invalid container entry'}), 400
        try:
            server_id = int(item.get('server_id'))
        except (TypeError, ValueError):
            return jsonify({'success': False, 'error': 'Invalid server_id'}), 400
        ref = item.get('container_id')
        if not isinstance(ref, str) or not _CONTAINER_REF_RE.match(ref):
            return jsonify({'success': False, 'error': 'Invalid container_id'}), 400
        targets.append((server_id, ref))

    from ..database_postgres import db_manager

    # Resolve each server IP once, from the DB (never from the client).
    server_ips = {}
    for server_id, _ref in targets:
        if server_id not in server_ips:
            row = db_manager.execute_query(
                'SELECT server_ip FROM servers WHERE id = %s',
                (server_id,), fetch_one=True,
            )
            server_ips[server_id] = row[0] if row else None

    def _act_one(target):
        server_id, ref = target
        server_ip = server_ips.get(server_id)
        if not server_ip:
            return {'server_id': server_id, 'container_id': ref,
                    'success': False, 'error': 'Unknown server'}
        try:
            ok, _out, err = svc.actuate(server_ip, ref, action)
        except Exception as exc:  # noqa: BLE001 - report per container
            ok, err = False, str(exc)
        if not ok:
            logger.error('docker %s %s on server %s failed: %s', action, ref, server_id, err)
        return {'server_id': server_id, 'container_id': ref,
                'success': bool(ok), 'error': None if ok else (err or f'{verb} failed').strip()}

    if action == 'stop' and len(targets) > 1:
        # Stop concurrently: each ``docker stop`` can wait up to the
        # container's grace period (10s by default) plus the SSH round trip,
        # so a sequential loop kept the browser waiting with no visible
        # result. Result order still follows the request.
        from concurrent.futures import ThreadPoolExecutor
        with ThreadPoolExecutor(max_workers=min(8, len(targets))) as pool:
            results = list(pool.map(_act_one, targets))
    else:
        # Start sequentially (dependencies between containers), then retry
        # each failure once now that its peers had a chance to come up.
        results = [_act_one(t) for t in targets]
        if action == 'start':
            for idx, res in enumerate(results):
                if not res['success'] and res['error'] != 'Unknown server':
                    results[idx] = _act_one(targets[idx])
    all_ok = all(r['success'] for r in results)

    if all_ok:
        return jsonify({'success': True, 'results': results}), 200
    failed = [r for r in results if not r['success']]
    return jsonify({
        'success': False,
        'error': '; '.join(f"{r['container_id'][:12]}: {r['error']}" for r in failed),
        'results': results,
    }), 502
