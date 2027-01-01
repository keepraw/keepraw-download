# AGENTS.md

## General rules

- Keep changes limited to the requested scope.
- Do not add frameworks, services, or dependencies without an explicit requirement.
- Read configuration from `.env` and keep secrets out of source, logs, and diagnostics.
- Write logs to standard output or standard error. Do not create application log files.
- Run the repository tests after code changes and report only tests that actually ran.
- Follow the [keepraw/ops deployment standard](https://github.com/keepraw/ops/blob/main/DEPLOY-STANDARD.md).
- Caddy owns ports 80 and 443. Project listeners stay on their registered loopback ports.
- Run daily services as an existing non-root account. Root manages `/opt/keepraw-download`, the unit, and the Caddy site.
- Preserve the service account, rclone authorization, queue, and downloaded data during upgrades.
- Do not run tests or user code on a production host.
- Use one branch and one pull request per task. Do not push directly to `main`.
- Use a one-line English commit message.

## Repository scope

This repository contains aria2, rclone, one systemd unit, an optional AriaNg static site, and the upload hook. Chat-agent integrations and organization-wide authentication belong in separate projects.

## Required checks

```bash
bash tests/bootstrap.sh
bash tests/deploy.sh
python3 tests/native.py
bash -n *.sh tests/*.sh
shellcheck -x *.sh tests/*.sh
```

Run network or production-like checks only in an isolated temporary directory with test credentials.
