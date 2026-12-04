from src.env_template import merge_env, sync_env_from_example

EXAMPLE = "# comment\nDOMAIN=example.com\nPORT=8080\nSECRET=changeme\n"


def test_creates_env_from_example_with_domain():
    out = merge_env(EXAMPLE, None, {'DOMAIN': 'my.domain.io'})
    assert out == "# comment\nDOMAIN=my.domain.io\nPORT=8080\nSECRET=changeme\n"


def test_appends_missing_keys_and_keeps_user_values():
    env = "PORT=9000\nDOMAIN=old.io\n"
    out = merge_env(EXAMPLE, env, {'DOMAIN': 'new.io'})
    lines = out.splitlines()
    assert "PORT=9000" in lines                 # user value kept
    assert "DOMAIN=new.io" in lines             # platform value instantiated
    assert "DOMAIN=old.io" not in lines
    assert "SECRET=changeme" in lines           # missing key appended
    assert lines.count("SECRET=changeme") == 1


def test_no_change_returns_none():
    env = "DOMAIN=d.io\nPORT=8080\nSECRET=x\n"
    assert merge_env(EXAMPLE, env, {'DOMAIN': 'd.io'}) is None


def test_domain_added_when_absent_from_example():
    out = merge_env("PORT=1\n", None, {'DOMAIN': 'd.io'})
    assert out.splitlines()[0] == "PORT=1"
    assert "DOMAIN=d.io" in out.splitlines()


def test_domain_added_when_only_commented_in_example():
    out = merge_env("# DOMAIN=example.com\nPORT=1\n", None, {'DOMAIN': 'd.io'})
    assert "DOMAIN=d.io" in out.splitlines()


def test_domain_added_to_existing_env_without_domain():
    out = merge_env("PORT=1\n", "PORT=2\n", {'DOMAIN': 'd.io'})
    lines = out.splitlines()
    assert "PORT=2" in lines and "DOMAIN=d.io" in lines
    assert merge_env("PORT=1\n", out, {'DOMAIN': 'd.io'}) is None  # idempotent


def test_export_prefix_and_local_sync(tmp_path):
    (tmp_path / '.env.example').write_text("export DOMAIN=x\nA=1\n")
    msg = sync_env_from_example(str(tmp_path), {'DOMAIN': 'd.io'})
    assert 'created' in msg
    assert (tmp_path / '.env').read_text() == "DOMAIN=d.io\nA=1\n"
    assert 'up to date' in sync_env_from_example(str(tmp_path), {'DOMAIN': 'd.io'})


def test_local_sync_without_example(tmp_path):
    assert 'No .env.example' in sync_env_from_example(str(tmp_path), {'DOMAIN': 'd.io'})
    assert not (tmp_path / '.env').exists()
