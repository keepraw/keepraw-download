# Deploy keepraw-download

## Basic information

The service follows the [keepraw/ops deployment standard](https://github.com/keepraw/ops/blob/main/DEPLOY-STANDARD.md).

| Item | Value |
| --- | --- |
| Project directory | `/opt/keepraw-download` |
| Systemd unit | `/etc/systemd/system/keepraw-download.service` |
| Service account | Existing non-root account from `RUN_USER` |
| Public site | Host Caddy site `/etc/caddy/sites/keepraw-download.caddy` |
| AriaNg and RPC | `127.0.0.1:8140` and `127.0.0.1:8141` |
| Persistent data | `.env`, `data/config/`, and `data/downloads/` |

Only host Caddy uses ports 80 and 443. Aria2 listens on the loopback address. Do not expose 8140 or 8141 directly.

The browser site does not use Basic Auth. AriaNg sends `token:<ARIA2_RPC_SECRET>` in every RPC request. Anyone who has the RPC token can control all aria2 tasks, so keep the token private and rotate it if it may have been exposed.

## First deployment

Prepare the host with keepraw/ops or use the pinned ops bootstrap invoked by `bootstrap.sh`. The host must provide systemd, Caddy 2, Git, curl, jq, OpenSSL, unzip, rclone, aria2, ACL support, and iproute2. The service account must already exist and must not be root or `caddy`.

Create a DNS record for the public hostname and allow TCP 80 and 443. Use a private root terminal with a TTY.

```bash
(set -o pipefail && curl -fsSL https://github.com/keepraw/keepraw-download/raw/main/bootstrap.sh | bash)
```

The installer performs these steps.

1. Verifies the host, Caddy configuration, project path, and ports.
2. Clones the `main` branch into `/opt/keepraw-download`.
3. Creates `.env`, selects `RUN_USER`, and generates `ARIA2_RPC_SECRET` when needed.
4. Configures the rclone remote and creates `/RemoteDownloads`.
5. Installs and starts the systemd service.
6. Downloads and verifies AriaNg and publishes the Caddy site.

Open `https://<hostname>/` and configure AriaNg with:

```text
Protocol: WebSocket
Host: <hostname>
Port: 443
Path: /jsonrpc
Secret: ARIA2_RPC_SECRET from .env
```

Download a small file and verify both the remote copy and local cleanup before using the service for large files.

## Manual deployment

Use a root shell for the project installation and a non-root account for the service.

```bash
install -m 755 -d /opt/keepraw-download
git clone https://github.com/keepraw/keepraw-download.git /opt/keepraw-download
cd /opt/keepraw-download
bash install.sh
```

The host Caddy main file must contain only `import sites/*.caddy`. Do not let the project replace an unrelated Caddy configuration.

## Upgrade

Pause new downloads, wait for active uploads, and make a backup before upgrading.

```bash
cd /opt/keepraw-download
git pull --ff-only
bash upgrade.sh
```

Use `bash upgrade.sh --site-only` when only the hostname or AriaNg assets need to change. The upgrade restarts aria2 and preserves `.env`, the rclone configuration, the queue, and downloaded files.

### Legacy root deployment

Check the actual account before changing an existing host.

```bash
systemctl show keepraw-download -p User -p MainPID
```

If the service still runs as `root`, do not run the new upgrade in place. Stop the service, make a backup, create an existing non-root account, and migrate the data and rclone authorization first.

```bash
systemctl stop keepraw-download
cd /opt/keepraw-download
bash migrate-user.sh <service-account>
bash upgrade.sh
```

The migration keeps the queue, download files, remote name, and destination. Verify ownership and run the rclone checks below before resuming downloads.

## Upload troubleshooting

The aria2 hook runs `upload.sh` after a task completes. It moves only the files reported by aria2 and leaves failed files in `data/downloads/`.

Check the service and hook output as root.

```bash
systemctl status keepraw-download --no-pager
journalctl -u keepraw-download -n 200 --no-pager
systemctl show keepraw-download -p User -p MainPID
```

Check the rclone remote as the service account.

```bash
runuser -u <RUN_USER> -- rclone --config /opt/keepraw-download/data/config/rclone.conf listremotes
runuser -u <RUN_USER> -- rclone --config /opt/keepraw-download/data/config/rclone.conf lsd <remote>:
runuser -u <RUN_USER> -- rclone --config /opt/keepraw-download/data/config/rclone.conf lsd <remote>:/RemoteDownloads
```

Common causes are an expired OneDrive token, a wrong `drive-name` in `data/config/script.conf`, a service account that cannot read `rclone.conf`, or a stale root-owned service. The hook keeps rclone errors on stderr so the exact reason appears in the journal.

Retry one task after fixing the remote.

```bash
cd /opt/keepraw-download
bash upload.sh <16-hex-gid>
```

Do not run `rclone move` over the whole download directory. It can move files belonging to other active tasks.

## Backup and recovery

Stop aria2 and wait for the upload queue to drain.

```bash
systemctl stop keepraw-download
install -d -m 700 /var/backups/keepraw-download
 tar --xattrs --acls -czf /var/backups/keepraw-download/keepraw-download-$(date +%F).tar.gz \
   /opt/keepraw-download/.env /opt/keepraw-download/data/config /opt/keepraw-download/data/downloads
```

Encrypt the archive and store it off the host. It contains the RPC token and rclone credentials. Record the deployed Git commit with the archive.

To recover, restore the project and data with the original ownership, verify the service account, then run `bash upgrade.sh`. Confirm the RPC endpoint and upload a small test file before resuming normal work.

## Shutdown

Disconnect clients, stop active downloads, wait for uploads, and keep a final backup.

```bash
cd /opt/keepraw-download
bash uninstall.sh
```

The command removes the managed Caddy site and systemd unit. It keeps `.env` and `data/` for recovery. Remove DNS, firewall rules, backups, and rclone authorization separately.
