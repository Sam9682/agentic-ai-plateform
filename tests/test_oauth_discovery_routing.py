"""OAuth discovery routing (RFC 9728 / RFC 8414) in the Traefik Proxy_Manager.

Unit tests of the generated routes, plus an optional integration test against
the public reverse proxy (set OAUTH_DISCOVERY_E2E_URL, e.g.
https://agentic-ai-plateform.com).
"""
import json
import os
import sys
import urllib.error
import urllib.request

import pytest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from src import frontend_manager as fm  # noqa: E402

DOMAIN = "partipolia.fr, agentic-ai-plateform.com"


@pytest.fixture(autouse=True)
def _as_app(monkeypatch):
    monkeypatch.setenv("OAUTH_AUTHORIZATION_SERVER_APP", "admin/ai-haccp")


def _routers(user="admin", app="ai-haccp"):
    return fm._build_route_config(user, app, "backend", 6233, DOMAIN)["http"]["routers"]


def test_prm_router_generated_for_every_app():
    r = _routers("demo", "other-app")
    prm = r["demo-other-app-oauth-prm"]
    assert "Path(`/.well-known/oauth-protected-resource/demo/other-app`)" in prm["rule"]
    assert "PathPrefix(`/.well-known/oauth-protected-resource/demo/other-app/`)" in prm["rule"]
    assert prm["service"] == "demo-other-app"
    assert prm["tls"] == {}
    assert "middlewares" not in prm  # no auth, no path stripping
    assert "demo-other-app-oauth-as" not in r  # only the configured app serves AS metadata


def test_prm_rule_is_segment_exact_and_read_only():
    rule = _routers()["admin-ai-haccp-oauth-prm"]["rule"]
    # A sibling app such as ai-haccp-evil must not match a bare string prefix.
    assert "PathPrefix(`/.well-known/oauth-protected-resource/admin/ai-haccp`)" not in rule
    for m in ("GET", "HEAD", "OPTIONS"):
        assert f"Method(`{m}`)" in rule
    assert "POST" not in rule
    assert rule.startswith("(Host(`partipolia.fr`) || Host(`agentic-ai-plateform.com`)) &&")


def test_main_app_route_unchanged():
    r = _routers()["admin-ai-haccp"]
    assert r["rule"].endswith("&& PathPrefix(`/admin/ai-haccp`)")
    assert r["middlewares"] == ["admin-ai-haccp-strip"]


def test_authorization_server_route_only_on_configured_app():
    r = _routers()
    assert "Path(`/.well-known/oauth-authorization-server`)" in r["admin-ai-haccp-oauth-as"]["rule"]
    assert r["admin-ai-haccp-oauth-as"]["service"] == "admin-ai-haccp"
    assert "admin-ai-hypervisia-oauth-as" not in _routers("admin", "ai-hypervisia")


def test_authorization_server_route_disabled_when_unset(monkeypatch):
    monkeypatch.delenv("OAUTH_AUTHORIZATION_SERVER_APP")
    assert not any(k.endswith("-oauth-as") for k in _routers())


@pytest.mark.parametrize("bad", ["a`b", "a/b", "../x", "a b", "", "a`) || PathPrefix(`/", "x\n"])
def test_unsafe_identifiers_get_no_discovery_router(bad):
    assert fm._build_discovery_routers("admin", bad, "Host(`d`)") == {}
    assert fm._build_discovery_routers(bad, "app", "Host(`d`)") == {}


@pytest.mark.parametrize("bad", ["admin", "a/b/c", "a`/b", "../b"])
def test_invalid_authorization_server_setting_ignored(monkeypatch, bad):
    monkeypatch.setenv("OAUTH_AUTHORIZATION_SERVER_APP", bad)
    assert fm._authorization_server_app() is None


# --------------------------------------------------------------------------
# Integration through the public reverse proxy (opt-in)
# --------------------------------------------------------------------------
ORIGIN = os.environ.get("OAUTH_DISCOVERY_E2E_URL", "").rstrip("/")
e2e = pytest.mark.skipif(not ORIGIN, reason="OAUTH_DISCOVERY_E2E_URL not set")
APP = os.environ.get("OAUTH_DISCOVERY_E2E_APP", "admin/ai-haccp")


def _get(path, method="GET", headers=None):
    req = urllib.request.Request(ORIGIN + path, method=method, headers=headers or {})
    try:
        with urllib.request.urlopen(req, timeout=15) as resp:
            return resp.status, dict(resp.headers), resp.read()
    except urllib.error.HTTPError as e:
        return e.code, dict(e.headers), e.read()


@e2e
def test_e2e_mcp_unauthenticated_401_and_challenge():
    status, headers, _ = _get(f"/{APP}/mcp", "POST", {"Accept": "application/json, text/event-stream",
                                                      "Content-Type": "application/json"})
    assert status == 401
    prm = f"{ORIGIN}/.well-known/oauth-protected-resource/{APP}/mcp"
    assert headers.get("WWW-Authenticate") == f'Bearer resource_metadata="{prm}"'


@e2e
def test_e2e_protected_resource_metadata():
    status, headers, body = _get(f"/.well-known/oauth-protected-resource/{APP}/mcp")
    assert status == 200
    assert headers["Content-Type"].startswith("application/json")
    doc = json.loads(body)
    assert doc["resource"] == f"{ORIGIN}/{APP}/mcp"
    assert "6232" not in body.decode()


@e2e
def test_e2e_authorization_server_metadata():
    status, headers, body = _get("/.well-known/oauth-authorization-server")
    assert status == 200 and headers["Content-Type"].startswith("application/json")
    doc = json.loads(body)
    assert doc["issuer"] == ORIGIN
    assert "6232" not in body.decode()


@e2e
@pytest.mark.parametrize("path", [
    "/.well-known/oauth-protected-resource/admin/does-not-exist/mcp",
    "/.well-known/oauth-protected-resource/nobody/ai-haccp/mcp",
    "/.well-known/oauth-protected-resource/admin/..%2f..%2fetc/mcp",
])
def test_e2e_unknown_application_is_404(path):
    status, headers, _ = _get(path)
    assert status == 404


@e2e
def test_e2e_existing_app_route_still_works():
    status, _, _ = _get(f"/{APP}/mcp", "GET", {"Accept": "application/json"})
    assert status in (401, 405)  # reaches the app, not the platform 404
