# keepraw-download

## What this is

`keepraw-download` runs aria2 and moves completed files to an rclone remote. The default destination is `/RemoteDownloads`. Files that fail to upload stay in `data/downloads/`.

The project contains one native systemd service, an optional AriaNg static site, and the upload hook.

## Install

Prepare the host according to the [keepraw/ops deployment standard](https://github.com/keepraw/ops/blob/main/DEPLOY-STANDARD.md). Use an existing non-root service account. The project uses root only to install files under `/opt/keepraw-download`, write the systemd unit, and update the host Caddy site.

Run the bootstrap entry point from a private root terminal with an allocated TTY.

```bash
(set -o pipefail && curl -fsSL https://github.com/keepraw/keepraw-download/raw/main/bootstrap.sh | bash)
```

The installer asks for the service account, hostname, and rclone remote. It generates a 256-bit `ARIA2_RPC_SECRET` when the value is empty. Open the HTTPS site after installation and enter this secret in AriaNg under Settings -> Aria2 RPC.

The browser does not receive the RPC secret automatically. The public site is protected by the aria2 RPC token, not a browser Basic Auth dialog.

## Local run

Use a new checkout and a non-root account. No OneDrive account is needed for the local test.

```bash
mkdir -p data/config data/test-remote
printf '[test]\ntype = alias\nremote = %s/data/test-remote\n' "$PWD" > data/config/rclone.conf
bash install.sh --prepare
bash run.sh
```

In another terminal, serve AriaNg locally.

```bash
bash run.sh --webui
```

Open `http://127.0.0.1:8140`, set the WebSocket endpoint to `127.0.0.1:8141/jsonrpc`, and enter the `ARIA2_RPC_SECRET` from `.env`.

## Tests

Run these checks from a development checkout. Do not run them on a production host.

```bash
bash tests/bootstrap.sh
bash tests/deploy.sh
python3 tests/native.py
bash -n *.sh tests/*.sh
shellcheck -x *.sh tests/*.sh
```

`tests/native.py` needs an unused local port 8141 and uses a local rclone alias. It never contacts OneDrive.

## Configuration

| File | Purpose |
| --- | --- |
| `.env` | Service account, hostname, RPC token, time zone, and BitTorrent switch |
| `data/config/rclone.conf` | The rclone credentials used by the service |
| `data/config/script.conf` | The remote name and destination directory |
| `data/config/aria2.session` | The aria2 queue |
| `data/config/native.conf` | Generated aria2 settings |
| `data/downloads/` | Local download files and failed uploads |
| `data/webui/` | Downloaded AriaNg files |

Never commit `.env`, rclone credentials, session files, or diagnostic output containing tokens.

## Deployment

See [DEPLOY.md](DEPLOY.md) for first deployment, upgrades, backups, recovery, shutdown, and rclone troubleshooting.
