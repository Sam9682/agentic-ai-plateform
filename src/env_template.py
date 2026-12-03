"""Instantiate an application's ``.env`` from its ``.env.example`` after a clone.

Rules applied by :func:`merge_env`:

* every ``KEY=...`` declared in ``.env.example`` but absent from ``.env`` is
  appended to ``.env`` (with its example value);
* keys the platform knows (e.g. ``DOMAIN``) are instantiated with the platform
  value whenever ``.env.example`` declares them, overwriting a stale value
  already in ``.env``;
* every other line already present in ``.env`` is kept untouched, so values a
  user customised survive a re-clone / git switch.
"""

import os
import re
import shlex
import subprocess

ENV_EXAMPLE_FILE = '.env.example'
ENV_FILE = '.env'

_KEY_RE = re.compile(r'^\s*(?:export\s+)?([A-Za-z_][A-Za-z0-9_]*)\s*=')


def _key_of(line):
    m = _KEY_RE.match(line)
    return m.group(1) if m else None


def _format_value(value):
    value = str(value)
    if value and re.search(r'[\s#"\'$`\\]', value):
        return '"' + value.replace('\\', '\\\\').replace('"', '\\"') + '"'
    return value


def merge_env(example_text, env_text, overrides):
    """Return the new ``.env`` content (or None when nothing changes).

    ``env_text`` is None when ``.env`` does not exist yet.
    """
    overrides = {k: v for k, v in (overrides or {}).items() if v is not None}
    example_lines = example_text.splitlines()
    example_keys = [k for k in (_key_of(l) for l in example_lines) if k]
    to_instantiate = {k: overrides[k] for k in example_keys if k in overrides}

    def render(line):
        key = _key_of(line)
        if key in to_instantiate:
            return f"{key}={_format_value(to_instantiate[key])}"
        return line

    if env_text is None:
        return '\n'.join(render(l) for l in example_lines) + '\n'

    env_lines = env_text.splitlines()
    present = set()
    new_lines = []
    for line in env_lines:
        key = _key_of(line)
        if key:
            present.add(key)
        new_lines.append(render(line))

    missing = []
    seen = set()
    for line in example_lines:
        key = _key_of(line)
        if key and key not in present and key not in seen:
            seen.add(key)
            missing.append(render(line))
    if missing:
        if new_lines and new_lines[-1].strip():
            new_lines.append('')
        new_lines.append(f'# Added automatically from {ENV_EXAMPLE_FILE}')
        new_lines.extend(missing)

    new_text = '\n'.join(new_lines) + '\n'
    return None if new_text == (env_text if env_text.endswith('\n') else env_text + '\n') else new_text


def sync_env_from_example(deployment_path, overrides, ssh_prefix=None, timeout=60):
    """Create / complete ``<deployment_path>/.env`` from ``.env.example``.

    ``ssh_prefix`` is the ``ssh ... user@host`` command for a remote server,
    None for the local host. Returns a short human-readable status message.
    """
    example_path = os.path.join(deployment_path, ENV_EXAMPLE_FILE)
    env_path = os.path.join(deployment_path, ENV_FILE)

    if ssh_prefix is None:
        if not os.path.isfile(example_path):
            return f'No {ENV_EXAMPLE_FILE} found, .env left unchanged'
        with open(example_path, encoding='utf-8') as f:
            example_text = f.read()
        env_text = None
        if os.path.isfile(env_path):
            with open(env_path, encoding='utf-8') as f:
                env_text = f.read()
        new_text = merge_env(example_text, env_text, overrides)
        if new_text is None:
            return '.env already up to date'
        with open(env_path, 'w', encoding='utf-8') as f:
            f.write(new_text)
        return f'.env {"created" if env_text is None else "updated"} from {ENV_EXAMPLE_FILE}'

    def remote(script, stdin=None):
        return subprocess.run(f"{ssh_prefix} {shlex.quote(script)}", shell=True, input=stdin,
                              capture_output=True, text=True, timeout=timeout)

    q_example, q_env = shlex.quote(example_path), shlex.quote(env_path)
    res = remote(f"cat {q_example}")
    if res.returncode != 0:
        return f'No {ENV_EXAMPLE_FILE} found, .env left unchanged'
    example_text = res.stdout
    res = remote(f"[ -f {q_env} ] && cat {q_env}")
    env_text = res.stdout if res.returncode == 0 else None
    new_text = merge_env(example_text, env_text, overrides)
    if new_text is None:
        return '.env already up to date'
    res = remote(f"cat > {q_env}", stdin=new_text)
    if res.returncode != 0:
        raise RuntimeError(f'Failed to write {env_path}: {res.stderr.strip()}')
    return f'.env {"created" if env_text is None else "updated"} from {ENV_EXAMPLE_FILE}'
