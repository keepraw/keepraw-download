#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")/.."

bash -n bootstrap.sh install.sh lib.sh run.sh uninstall.sh upgrade.sh upload.sh

grep -Fq 'keepraw/ops' bootstrap.sh
grep -Fq 'sha256sum -c' bootstrap.sh
grep -Fq 'git clone --branch main' bootstrap.sh
if grep -Eiq 'mcp|magpie|openclaw|WEBUI_PASSWORD_HASH' -- *.sh *.md .env.example; then
  echo 'obsolete integration references remain.' >&2
  exit 1
fi
if grep -nP '[^\x00-\x7F]' README.md DEPLOY.md AGENTS.md; then
  echo 'documentation must be ASCII English.' >&2
  exit 1
fi

git diff --check
echo 'bootstrap and documentation checks passed.'
