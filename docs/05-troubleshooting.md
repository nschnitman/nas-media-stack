# 5. Troubleshooting

## A container won't start or keeps restarting

```bash
docker ps -a --filter status=exited
docker logs --tail 50 <container>
```

It's almost always one of two things: permissions on the config folder, or an empty variable in `.env`. Validate the compose file with:

```bash
docker compose config >/dev/null && echo "compose OK"
```

## `network mediastack declared as external, but could not be found`

You didn't run `./scripts/init.sh` on that machine. Run it, or create the network by hand:

```bash
docker network create mediastack
```

## Permission denied / "Folder is not writable by user"

The folders must belong to the same `PUID:PGID` you set in `.env`:

```bash
sudo chown -R 1000:1000 /srv/mediastack/data /srv/mediastack/config
sudo chown -R 1000:1000 /srv/mediastack/config/seerr
```

(replace `1000:1000` with yours)

In an *unprivileged* Proxmox LXC, uid 1000 inside is uid 101000 outside: if the disks come from a host mount point, give that uid permissions on the host (or use a privileged LXC for the one that handles files).

## It takes twice the space / no hardlink

- `torrents` and `media` must be on **the same disk / mount / NFS export**.
- In Radarr and Sonarr: *Settings → Media Management → Show Advanced → Use Hardlinks instead of Copy*.
- Every app must mount the whole folder as `/data` (not `/downloads` on one side and `/movies` on the other).
- On Unraid with cache pools, see the [TRaSH guide](https://trash-guides.info/File-and-Folder-Structure/Hardlinks-and-Instant-Moves/).

## Radarr says "Import failed, path does not exist"

The torrent client and Radarr see the download at different paths. In this repo both see `/data/torrents/...`, so check that you didn't change the volumes and that the qBittorrent category points to `/data/torrents/movies`.

## Jackett: indexer with "Cloudflare" or "challenge"

- Make sure Jackett has `http://flaresolverr:8191` set as the FlareSolverr API URL.
- `docker logs flaresolverr` to see whether it's solving.
- Some sites change often: try another indexer.

## Seerr can't find Plex

- From inside the container, Plex is `host.docker.internal:32400` when it runs on the same machine (not `localhost`), or the Plex machine's IP when it runs elsewhere.
- Test it: `docker exec seerr wget -qO- http://host.docker.internal:32400/identity`.
- If the host has a firewall (ufw), allow port 32400 from the Docker network.

## Plex doesn't show up in my account

`PLEX_CLAIM` lasts 4 minutes. Stop Plex, delete `CONFIG_ROOT/plex`, get a new claim and start it again:

```bash
cd plex
docker compose down
sudo rm -rf /srv/mediastack/config/plex
nano .env   # new PLEX_CLAIM
docker compose up -d
```

## Portainer: "Your Portainer instance timed out"

You didn't create the admin within the first 5 minutes: `docker restart portainer` and open it again.

## qBittorrent: I don't know the password

```bash
docker logs qbittorrent 2>&1 | grep -i password
```

If you already changed it and forgot it: stop the container, delete the `WebUI\Password_PBKDF2` lines from `CONFIG_ROOT/qbittorrent/qBittorrent/qBittorrent.conf` and start it again: it generates a new temporary one.

## Nothing works after a power outage

See the tip ["After a power outage, check for `Exited` containers"](nico-tips.md#after-a-power-outage-check-for-exited-containers).
