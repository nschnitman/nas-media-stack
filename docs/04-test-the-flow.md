# 4. Test the flow end to end

Pick a small, old movie (under 2 GB, one you have the right to download). You'll follow it through every step.

| # | Where to look | What you should see |
|---|---|---|
| 1 | **Seerr** → search the movie → **Request** | The request shows up under *Requests* as "Approved" (if you're admin it's approved automatically). |
| 2 | **Radarr** → *Movies* | The movie was added. Under *Activity → Queue* the search starts. |
| 3 | **Radarr** → *Activity → History* | "Grabbed": it found a release in Jackett and sent it to the client. |
| 4 | **qBittorrent** | The torrent downloading, in the `movies` category, into `/data/torrents/movies`. |
| 5 | **Radarr** → *History* | "Imported": it moved it to `/data/media/movies/Title (Year)/`. |
| 6 | **Plex** | The movie shows up under Movies (within seconds if you set up *Connect → Plex*). |
| 7 | **Seerr** | The request changes to **Available**. |
| 8 | **Bazarr** → *Movies* | Subtitles are downloaded automatically within a few minutes. |

## Confirm the hardlink worked

On the machine running `nas-media`:

```bash
ls -li /srv/mediastack/data/torrents/movies/*/*.mkv /srv/mediastack/data/media/movies/*/*.mkv
```

If the first number (the *inode*) is **the same** for both files, it's a hardlink: the file exists only once on disk. If it's different, it was copied (and takes twice the space): see [troubleshooting](05-troubleshooting.md#it-takes-twice-the-space--no-hardlink).

## If it got stuck somewhere

| Stuck between | Check |
|---|---|
| 1 → 2 | Seerr → Settings → Services: Radarr is set as *Default* and the test passes. |
| 2 → 3 | Radarr → *Settings → Indexers*: test. Jackett: the indexer responds. FlareSolverr logs. |
| 3 → 4 | Radarr → *Settings → Download Clients*: test. The `movies` category exists. |
| 4 → 5 | Radarr → *Activity → Queue*: usually a permissions or path error. |
| 5 → 6 | The Plex library points to `/data/media/movies`. Scan it by hand. |
| 6 → 7 | Seerr → Settings → Plex: the library is checked; run a scan. |

Next: [Troubleshooting](05-troubleshooting.md).
