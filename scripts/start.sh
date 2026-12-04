#!/bin/sh

CDPATH= cd -- "$(dirname -- "$0")/.." || exit 1

if ! command -v bun >/dev/null 2>&1; then
    export PATH="$HOME/.bun/bin:$PATH"
fi
if ! command -v bun >/dev/null 2>&1; then
    printf '%s\n' 'Bun is required. Run bash scripts/install.sh to set up Bambu Recordings.' >&2
    exit 1
fi

if [ ! -f dist/server.js ]; then
    printf '%s\n' 'The web app needs a build. Run bash scripts/install.sh to set up Bambu Recordings.' >&2
    exit 1
fi

exec bun run start "$@"
