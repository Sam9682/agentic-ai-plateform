"""Instantiate an application's ``.env`` from its ``.env.example`` after a clone.

Rules applied by :func:`merge_env`:

* every ``KEY=...`` declared in ``.env.example`` but absent from ``.env`` is
  appended to ``.env`` (with its example value);
* keys the platform knows (e.g. ``DOMAIN`` from ``conf/deploy.ini``) are always
  written with the platform value, overwriting a stale value already in
  ``.env``, and appended when neither file declares them;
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
    to_instantiate = {k: v for k, v in (overrides or {}).items() if v not in (None, '')}
    example_lines = example_text.splitlines()

    def render(line):
        key = _key_of(line)
        if key in to_instantiate:
            return f"{key}={_format_value(to_instantiate[key])}"
        return line

    env_lines = env_text.splitlines() if env_text is not None else []
    present = set()
    new_lines = []
    for line in env_lines:
        key = _key_of(line)
        if key:
            present.add(key)
        new_lines.append(render(line))

    if env_text is None:
        # Fresh .env: start from a full copy of .env.example (comments included).
        new_lines = [render(l) for l in example_lines]
        present = {k for k in (_key_of(l) for l in example_lines) if k}
    else:
        missing = []
        for line in example_lines:
            key = _key_of(line)
            if key and key not in present:
                present.add(key)
                missing.append(render(line))
        if missing:
            if new_lines and new_lines[-1].strip():
                new_lines.append('')
            new_lines.append(f'# Added automatically from {ENV_EXAMPLE_FILE}')
            new_lines.extend(missing)

    # Platform values (e.g. DOMAIN from conf/deploy.ini) are always present in
    # .env, even when .env.example does not declare them.
    platform = [f"{k}={_format_value(v)}" for k, v in to_instantiate.items() if k not in present]
    if platform:
        if new_lines and new_lines[-1].strip():
            new_lines.append('')
        new_lines.append('# Platform settings (from conf/deploy.ini)')
        new_lines.extend(platform)

    new_text = '\n'.join(new_lines) + '\n'
    if env_text is not None and new_text == (env_text if env_text.endswith('\n') else env_text + '\n'):
        return None
    return new_text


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
