#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
case "$(uname -s)" in Darwin|Linux) ;; *) printf 'On Windows, use scripts/install.ps1.\n' >&2; exit 1;; esac
scratch="$(mktemp -d)"
trap 'rm -rf -- "$scratch"' EXIT

bootstrap() {
  local url="$1" installer="$scratch/installer.sh"
  if ! command -v curl >/dev/null; then
    printf 'Install curl to download missing runtimes.\n' >&2
    exit 1
  fi
  curl --fail --silent --show-error --location --retry 3 "$url" -o "$installer"
  bash "$installer"
}

if ! command -v bun >/dev/null; then
  export PATH="${BUN_INSTALL:-$HOME/.bun}/bin:$PATH"
  if ! command -v bun >/dev/null; then
    printf 'Installing Bun…\n'
    bootstrap https://bun.com/install
  fi
fi
bun --version
if ! .venv/bin/python -c 'import sys, pip; assert sys.version_info >= (3, 9)' >/dev/null 2>&1; then
  if ! (python3 -c 'import sys; assert sys.version_info >= (3, 9)' &&
        python3 -m venv --clear .venv) >/dev/null 2>&1; then
    export PATH="$HOME/.local/bin:$PATH"
    if ! command -v uv >/dev/null; then
      printf 'Installing uv to set up Python…\n'
      UV_NO_MODIFY_PATH=1 bootstrap https://astral.sh/uv/install.sh
    fi
    uv python install 3.12
    managed_python="$(uv python find --managed-python 3.12)"
    "$managed_python" -m venv --clear .venv
  fi
fi
.venv/bin/python -m pip install --disable-pip-version-check -r requirements.txt
.venv/bin/python scripts/validate_web.py

bun install --frozen-lockfile
bun run check
bun run build
mkdir -p "$HOME/.local/bin"
ROOT="$ROOT" .venv/bin/python - <<'PY'
from pathlib import Path
import os
import shlex

root = Path(os.environ["ROOT"])
entry_points = {
    "bambu-recordings-web": [root / "scripts/start.sh"],
    "bambu-recordings-cli": [root / ".venv/bin/python", root / "python/h2c_recordings.py"],
}
for name, command in entry_points.items():
    path = Path.home() / ".local/bin" / name
    arguments = " ".join(shlex.quote(str(arg)) for arg in command)
    path.write_text(f'#!/bin/sh\nexec {arguments} "$@"\n')
    path.chmod(0o755)
PY
printf '\nReady. Run ./scripts/start.sh and open http://127.0.0.1:3210\n'
