# 1. Prepare the machine

## What you need

- An always-on Linux machine: a NAS (TrueNAS, Unraid, Synology with Docker), a VM or LXC on Proxmox, or a mini PC.
- **Docker** and **Docker Compose v2** (`docker compose version` must work).
- Disk space: as much as you want to store. All the app configs together take a few GB (Plex's grows the most, because of thumbnails).
- A free [Plex](https://www.plex.tv) account.

> On Mac or Windows with Docker Desktop, Plex does **not** work well with `network_mode: host`. Use Linux.

### Install Docker (Debian/Ubuntu)

```bash
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker $USER   # log out and back in so the group applies
```

### If you use a Proxmox LXC

Docker inside an LXC needs *nesting*: in Proxmox, **LXC → Options → Features → Nesting ✔** (or `pct set <ID> --features nesting=1`). Pass the NAS disks to the LXC as a *mount point* (`pct set <ID> -mp0 /mnt/your-disk,mp=/srv/mediastack/data`).

## Pick a user and paths

Every app has to write as **the same user**; otherwise one downloads a file and another can't move it.

```bash
id
# uid=1000(user) gid=1000(user) ...
```

Those numbers go into `PUID` and `PGID` in every `.env`.

Default paths:

| Variable | Sample value | What it stores |
|---|---|---|
| `CONFIG_ROOT` | `/srv/mediastack/config` | Each app's config and databases |
| `DATA_ROOT` | `/srv/mediastack/data` | Downloads **and** library, together |
| `PLEX_TRANSCODE_DIR` | `/srv/mediastack/transcode` | Plex temp files |

If your disks live somewhere else (for example `/mnt/tank/data`), change the paths in the `.env` files. The only thing that matters is that **`DATA_ROOT` is the same in `nas-media` and `plex`**.

## The `/data` layout

`init.sh` creates it for you:

```text
/srv/mediastack/data
├── torrents          ← where qBittorrent and Deluge download
│   ├── movies
│   └── tv
└── media             ← what Plex sees
    ├── movies
    └── tv
```

Why everything under one folder? Because then Radarr and Sonarr can "move" a file from `torrents` to `media` with a **hardlink**: it's instant, it doesn't take twice the space, and the torrent keeps seeding. If `torrents` and `media` were on different disks or mounts, every movie would take twice the space. More in the [tips](nico-tips.md).

## Run the setup script

```bash
./scripts/init.sh                 # everything on this machine
./scripts/init.sh nas-media       # or only what runs on this machine
```

It does this:

1. Copies `.env.example` → `.env` in each stack (if it doesn't exist).
2. Creates the `mediastack` Docker network, shared by the stacks when they run on the same machine.
3. Creates the config folders and the `/data` layout.
4. Gives them to `PUID:PGID` (and to Seerr, which always runs as uid 1000).

It uses `sudo` when needed to create folders under `/srv`.

Next: [Deploy the stacks](02-deploy.md).
