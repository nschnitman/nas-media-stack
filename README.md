# nas-media-stack

Your own "home Netflix": someone requests a movie or show in **Seerr** and, without touching anything else, it shows up in **Plex** with subtitles.

Four Docker Compose stacks, ready to copy and run:

| Folder | What's inside | What it's for |
|---|---|---|
| [`nas-media`](nas-media/) | Radarr, Sonarr, Bazarr, qBittorrent, Deluge, Cleanuparr | Downloading and organizing files |
| [`nas-tools`](nas-tools/) | Seerr, Jackett, FlareSolverr, Wizarr | Requesting, searching and inviting |
| [`plex`](plex/) | Plex | Playback |
| [`portainer`](portainer/) | Portainer (+ agent) | Managing every container from your browser |

You can run everything on a single machine (simplest) or split it across several, for example one LXC for `nas-media`, another for `nas-tools` and a VM for Plex.

## The flow

```mermaid
flowchart LR
    U([Friend]) -->|requests a movie| S[Seerr]
    S -->|movies| R[Radarr]
    S -->|shows| SO[Sonarr]
    R & SO -->|search| J[Jackett]
    J -.->|behind Cloudflare| F[FlareSolverr]
    R & SO -->|send the torrent| Q[qBittorrent / Deluge]
    Q -->|downloads to /data/torrents| D[(/data)]
    R & SO -->|hardlink into /data/media| D
    C[Cleanuparr] -.->|removes stalled downloads| Q
    R & SO -->|notify| P[Plex]
    B[Bazarr] -->|fetches subtitles| D
    P -->|"available ✔"| S
    W[Wizarr] -->|invites friends| P
```

## Quick start (everything on one machine)

You need Linux with Docker and Docker Compose (a NAS, a VM, an LXC or a mini PC).

```bash
git clone <this-repo-url> nas-media-stack
cd nas-media-stack
./scripts/init.sh          # creates the .env files, folders, permissions and network
```

Review the `.env` files in `nas-media`, `nas-tools` and `plex` (paths, PUID/PGID, time zone). Get your `PLEX_CLAIM` from <https://www.plex.tv/claim> and paste it into `plex/.env`. Then:

```bash
(cd nas-media && docker compose up -d)
(cd nas-tools && docker compose up -d)
(cd plex      && docker compose up -d)
(cd portainer && docker compose up -d)
./scripts/check.sh
```

Once everything is up, follow the guide to wire the pieces together.

## Step-by-step guide

1. [Prepare the machine](docs/01-prepare-host.md)
2. [Deploy the stacks](docs/02-deploy.md) (one machine or split)
3. [Connect everything](docs/03-connect.md): the important part
4. [Test the flow end to end](docs/04-test-the-flow.md)
5. [Troubleshooting](docs/05-troubleshooting.md)
6. 💡 [Nico's tips](docs/nico-tips.md)

## Ports

| Service | Stack | Port | URL |
|---|---|---|---|
| Radarr | nas-media | 7878 | `http://IP:7878` |
| Sonarr | nas-media | 8989 | `http://IP:8989` |
| Bazarr | nas-media | 6767 | `http://IP:6767` |
| qBittorrent | nas-media | 8080 | `http://IP:8080` |
| Deluge | nas-media | 8112 | `http://IP:8112` |
| Cleanuparr | nas-media | 11011 | `http://IP:11011` |
| Seerr | nas-tools | 5055 | `http://IP:5055` |
| Jackett | nas-tools | 9117 | `http://IP:9117` |
| FlareSolverr | nas-tools | 8191 | (no UI, API only) |
| Wizarr | nas-tools | 5690 | `http://IP:5690` |
| Plex | plex | 32400 | `http://IP:32400/web` |
| Portainer | portainer | 9443 | `https://IP:9443` |

## What this repo does NOT include

No real `.env`, no API keys, no users or passwords, no real IPs. Everything in the `.env.example` files and in the guide is sample data. Each app generates its own keys the first time it starts, and you copy them by hand from one app to another following the guide.

## Disclaimer

This is a tool to organize your own library. Use it with content you have the right to download and share, and follow the laws of your country.
