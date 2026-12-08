# 💡 Nico's tips

Things I learned building and running this stack at home. None of them are required, but they'll save you headaches.

## Setup

### One single `/data` folder for everything
In my first setup, downloads and library were mounted separately (`/downloads` on one side, `/movies` on the other). Result: Radarr **copies** every movie instead of hardlinking it, and each one takes twice the space until the torrent is deleted. This repo already comes fixed: every app mounts the same folder as `/data`. Don't change it.

### Split by role
I run it on Proxmox: an LXC for `nas-media` (what touches files), an LXC for `nas-tools` (what requests and searches, with no access to the disks), one VM for Plex and another for Portainer. If I update Seerr and it breaks, Plex keeps working. To start, though, put everything on one machine: it's easy to split later.

### Manage everything from Portainer
One central Portainer and an agent on each machine. You see logs, restart and update everything from the browser, without SSH.

### Static IPs
Give each machine a static IP (or a DHCP reservation on your router). If one changes its IP, every connection between apps breaks and you won't notice until a request never arrives.

## Security

### Don't open more ports than you need on your router
The only ones that can be open are Plex (32400) and, if you want, the torrent port. **Never** expose Radarr, Sonarr, qBittorrent, Deluge, Jackett or Portainer to the internet. I cleaned up my router's port forwards and found things I wasn't even using anymore: check yours every now and then.

### If your friends request from outside, expose only Seerr
Publish Seerr (and Wizarr for invites) behind a reverse proxy with HTTPS, for example Nginx Proxy Manager or a Cloudflare Tunnel. To reach everything else yourself from outside, use a VPN like [Tailscale](https://tailscale.com).

### A password on everything, even on your home network
Radarr, Sonarr, Bazarr and Jackett: **Forms** authentication. qBittorrent and Deluge: change the default password on day one.

### API keys are passwords
Keep them in a password manager. Don't send them over chat or commit them to a repo. This repo has a `.gitignore` that keeps `.env` files out: if you fork it, keep it.

## Maintenance

### After a power outage, check for `Exited` containers
It happened to me: after an outage, some containers end up `Exited (255)` and don't come back on their own, even with `restart: unless-stopped`. And a container created without a restart policy (happened to me with Wizarr) stays down forever without anyone noticing.

```bash
docker ps -a --filter status=exited
docker inspect -f '{{.Name}} → {{.HostConfig.RestartPolicy.Name}}' $(docker ps -aq)
docker start <container>
```

On Proxmox, go through every LXC/VM. `./scripts/check.sh` tells you in a second what isn't answering.

### Update by hand, not blindly
Run `docker compose pull && docker compose up -d` when you have time to check everything still works. If a new version breaks something, pin the previous one in the compose (`image: lscr.io/linuxserver/radarr:5.x.x`) until it's fixed. Tools that auto-update overnight (like Watchtower) wake you up to a broken stack.

### Back up the config
The valuable part isn't the movies (you can download them again), it's the config: profiles, indexers, users, history. Radarr and Sonarr back themselves up (*System → Backup*). For the rest: stop the stack and copy `CONFIG_ROOT`.

```bash
(cd nas-media && docker compose down)
sudo tar czf ~/mediastack-backup-$(date +%F).tgz /srv/mediastack/config
(cd nas-media && docker compose up -d)
```

### Cleanuparr: watch first, delete later
Start each rule in test mode and watch the logs for a few days before letting it delete anything.

### If you're coming from Overseerr
Seerr is the continuation of Overseerr and Jellyseerr. I migrated and left the old Overseerr stopped. Before deleting the old config, read the [Seerr migration guide](https://docs.seerr.dev) and keep a copy.

## Proxmox

### Intel NIC that hangs under heavy traffic
Some Intel NICs (`e1000e` driver) hang under load, and torrents generate plenty of it. If you see `Detected Hardware Unit Hang` in the host's `dmesg`, turn off offloading:

```bash
ethtool -K eno1 tso off gso off   # replace eno1 with your NIC
```

To make it permanent, add it as a `post-up` line in `/etc/network/interfaces`.

### Docker in an LXC
Enable *nesting* on the LXC. If the LXC is *unprivileged*, watch out for permissions on the disks you pass in from the host (see [troubleshooting](05-troubleshooting.md#permission-denied--folder-is-not-writable-by-user)).

## Upgrades once it works

- **[Prowlarr](https://prowlarr.com)** instead of Jackett: add your indexers once and it syncs them to Radarr and Sonarr.
- **[Recyclarr](https://recyclarr.dev)**: applies the [TRaSH Guides](https://trash-guides.info) quality profiles without doing it by hand.
- **Quality with your friends in mind**: if they watch from outside, a 60 GB 4K remux forces Plex to transcode. A well-compressed 1080p works better for everyone.
- **Spanish subtitles**: in Bazarr, Subdivx usually has the best ones for Latin American Spanish.
- **VPN for torrents**: if it worries you, put qBittorrent behind [Gluetun](https://github.com/qdm12/gluetun).
- **Hardware transcoding**: with Plex Pass and an Intel CPU with QuickSync, uncomment `/dev/dri` in `plex/docker-compose.yml`.
