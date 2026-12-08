# 2. Deploy the stacks

## Option A: everything on one machine (recommended to start)

```bash
./scripts/init.sh
nano nas-media/.env     # check PUID, PGID, TZ and paths
nano nas-tools/.env
nano plex/.env          # same + PLEX_CLAIM
```

Get `PLEX_CLAIM` from <https://www.plex.tv/claim> (logged in with your account). **It expires after 4 minutes**, so copy it right before starting Plex.

```bash
(cd nas-media && docker compose up -d)
(cd nas-tools && docker compose up -d)
(cd plex      && docker compose up -d)
(cd portainer && docker compose up -d)
./scripts/check.sh
```

Everything should show ✔. The first time it can take a few minutes to pull the images and start.

Since `nas-media` and `nas-tools` share the `mediastack` Docker network, the apps find each other by name: from Seerr, Radarr is `http://radarr:7878`. Plex is the exception: it runs in host mode, so from the containers it's reachable as `http://host.docker.internal:32400`.

## Option B: split across several machines

This is how I run it, on Proxmox:

| Machine (example) | What runs there | Sample IP |
|---|---|---|
| LXC `nas-media` | `nas-media` + Portainer agent | `192.168.1.20` |
| LXC `nas-tools` | `nas-tools` + Portainer agent | `192.168.1.21` |
| VM `plex` | `plex` | `192.168.1.22` |
| VM `portainer` | `portainer` | `192.168.1.23` |
| NAS (TrueNAS or other) | The disks, shared over NFS | `192.168.1.10` |

Why split? If one part breaks or gets updated, the others keep running. And Plex can live on the machine with the best CPU or GPU.

1. **The data folder.** `nas-media` needs the whole `DATA_ROOT` (torrents + media) and Plex needs `DATA_ROOT/media`. If they're on different machines, share it from the NAS over NFS and mount it **at the same path** on both. Example `/etc/fstab` line:

   ```text
   192.168.1.10:/mnt/tank/data  /srv/mediastack/data  nfs  defaults,_netdev  0  0
   ```

   Torrents and library must be in **the same export**; otherwise you lose hardlinks. `nas-tools` doesn't need the data at all.

2. **Prepare and start each machine with its own part:**

   ```bash
   # on nas-media
   ./scripts/init.sh nas-media
   (cd nas-media && docker compose up -d)
   docker compose -f portainer/agent.compose.yml up -d

   # on nas-tools
   ./scripts/init.sh nas-tools
   (cd nas-tools && docker compose up -d)
   docker compose -f portainer/agent.compose.yml up -d

   # on plex
   ./scripts/init.sh plex
   (cd plex && docker compose up -d)

   # on portainer
   (cd portainer && docker compose up -d)
   ```

3. **Use IPs instead of names** when connecting apps on different machines:

   | From | To | Address |
   |---|---|---|
   | Seerr (nas-tools) | Radarr / Sonarr (nas-media) | `http://192.168.1.20:7878` / `:8989` |
   | Radarr / Sonarr (nas-media) | Jackett (nas-tools) | `http://192.168.1.21:9117/...` |
   | Jackett (nas-tools) | FlareSolverr (nas-tools) | `http://flaresolverr:8191` (same machine) |
   | Radarr / Sonarr, Seerr, Wizarr | Plex | `http://192.168.1.22:32400` |

4. Check everything at once:

   ```bash
   MEDIA_HOST=192.168.1.20 TOOLS_HOST=192.168.1.21 PLEX_HOST=192.168.1.22 PORTAINER_HOST=192.168.1.23 ./scripts/check.sh
   ```

> Tip: give each machine a static IP (or a DHCP reservation on your router). If one changes, every connection between apps breaks.

## Useful commands

```bash
docker compose ps                              # stack status
docker compose logs -f radarr                  # live logs for one app
docker compose pull && docker compose up -d    # update
docker compose down                            # stop (keeps config and data)
```

You can also load each `docker-compose.yml` as a **Stack** in Portainer (*Stacks → Add stack → Web editor*, paste the compose and add the `.env` variables below it). That's how I manage mine: all from Portainer.

Next: [Connect everything](03-connect.md).
