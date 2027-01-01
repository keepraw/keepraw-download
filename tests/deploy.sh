#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")/.."
work=$(mktemp -d)
trap 'rm -r -- "$work"' EXIT
mkdir -p "$work/site/public" "$work/caddy/sites"
printf 'import sites/*.caddy\n' >"$work/caddy/Caddyfile"

# Generate the managed site without a password hash or an embedded RPC token.
bash -c 'set -euo pipefail; cd "$1"; source ./lib.sh; domain=dl.example.com; write_site "$2"' _ "$PWD" "$work/site" >"$work/caddy/sites/keepraw-download.caddy"

caddy adapt --config "$work/caddy/Caddyfile" --adapter caddyfile 2>/dev/null >"$work/caddy.json"
jq -e '
  ([.. | objects | .http_basic? // empty] | length) == 0 and
  ([.. | objects | select(.handler? == "reverse_proxy") | .upstreams[]?.dial] | index("127.0.0.1:8141")) != null and
  ([.. | objects | select(.handler? == "file_server") | .root] | any(.[]; type == "string" and endswith("/public")))
' "$work/caddy.json" >/dev/null

if grep -Eiq 'mcp|magpie|openclaw|WEBUI_PASSWORD_HASH' -- *.sh *.md .env.example; then
  echo 'obsolete integration references remain.' >&2
  exit 1
fi

git diff --check
echo 'deployment checks passed.'
