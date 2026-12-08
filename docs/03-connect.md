# 3. Connect everything

Go in this order: first what downloads, then what searches, then what requests. Each app generates its own **API key**: you copy it from one app and paste it into another.

> `IP` = the machine's IP (for example `192.168.1.20`). Names like `radarr`, `jackett` or `host.docker.internal` work when everything runs on the same machine. If you split it, replace them with IPs following the table in [option B](02-deploy.md#option-b-split-across-several-machines).

Write down every user, password and API key you create in a safe place (a password manager). **Don't commit them to any repo.**

---

## 3.1 qBittorrent (main client)

1. On first start it generates a temporary password. Find it in the logs:

   ```bash
   docker logs qbittorrent 2>&1 | grep -i password
   ```

2. Open `http://IP:8080` and log in as `admin` with that password.
3. **Tools → Options → Web UI**: set your permanent username and password.
4. **Options → Downloads**:
   - Default Torrent Management Mode: **Automatic**.
   - Default Save Path: `/data/torrents`.
5. **Options → Connection**: listening port `6881` (the `QBIT_TORRENT_PORT` value) and uncheck UPnP.
6. In the left panel, **Categories → right click → Add category**:
   - `movies` → path `/data/torrents/movies`
   - `tv` → path `/data/torrents/tv`

## 3.2 Deluge (optional, second client)

Use **one** as your main client. Deluge is useful if you already know it or want to keep private trackers separate.

1. Open `http://IP:8112`. Default password: `deluge`. Change it when asked.
2. **Connection Manager**: connect to the daemon at `127.0.0.1:58846`.
3. **Preferences → Downloads**: folder `/data/torrents`.
4. **Preferences → Network**: uncheck "Use Random Port" and set `6882` (the `DELUGE_TORRENT_PORT` value).
5. **Preferences → Plugins**: enable **Label**. Radarr and Sonarr create the labels themselves.

## 3.3 FlareSolverr

It has no UI. It just needs to be running:

```bash
curl http://IP:8191
# {"msg": "FlareSolverr is ready!", ...}
```

## 3.4 Jackett (indexers)

1. Open `http://IP:9117`.
2. At the very bottom, in **Jackett Configuration**:
   - **Admin password**: set one.
   - **FlareSolverr API URL**: `http://flaresolverr:8191` → **Apply server settings**.
3. **+ Add indexer**: add the indexers you use. Test them with the wrench button ("Test").
4. Copy the **API Key** at the top right.
5. On each indexer, **Copy Torznab Feed** gives you the URL that goes into Radarr and Sonarr. It looks like this:

   ```text
   http://jackett:9117/api/v2.0/indexers/INDEXER-NAME/results/torznab/
   ```

   If Jackett runs on a different machine than Radarr/Sonarr, replace `jackett` with its IP. To have the button give you the right URL directly, set that address in **Jackett Configuration → Base URL override**.

> Lots of indexers? Check out [Prowlarr](https://prowlarr.com) in the [tips](nico-tips.md): it syncs them to Radarr and Sonarr automatically.

## 3.5 Radarr (movies)

1. Open `http://IP:7878`. It asks you to set up authentication: choose **Forms (Login Page)**, with a username and password.
2. **Settings → Media Management**:
   - Check **Rename Movies**.
   - At the top, **Show Advanced** → under *Importing*, check **Use Hardlinks instead of Copy**.
   - **Root Folders → Add Root Folder**: `/data/media/movies`.
3. **Settings → Download Clients → +**:
   - **qBittorrent**: Host `qbittorrent`, Port `8080`, username and password from 3.1, Category `movies`. **Test** → **Save**.
   - (Optional) **Deluge**: Host `deluge`, Port `8112`, password from 3.2, Category `movies`.
4. **Settings → Indexers → + → Torznab**:
   - URL: the one from Jackett (3.4).
   - API Key: Jackett's.
   - Categories: keep the movie ones (2000…).
   - **Test** → **Save**. Repeat for each indexer.
5. **Settings → Connect → + → Plex Media Server**: Host `host.docker.internal`, Port `32400`, **Authenticate with Plex.tv**. This way Plex scans as soon as an import finishes.
6. **Settings → General**: copy the **API Key** (Seerr, Bazarr and Cleanuparr need it).

## 3.6 Sonarr (TV)

Same as Radarr, changing:

| | Radarr | Sonarr |
|---|---|---|
| URL | `http://IP:7878` | `http://IP:8989` |
| Root folder | `/data/media/movies` | `/data/media/tv` |
| qBittorrent category | `movies` | `tv` |
| Torznab categories | movies (2000…) | TV (5000…) |
| Rename | Rename Movies | Rename Episodes |

Don't forget **Use Hardlinks instead of Copy**, the Plex connection, and copying the **API Key**.

## 3.7 Plex

1. Open `http://IP:32400/web` **from the same network** (the first time, Plex only allows setup from the LAN).
2. If you used `PLEX_CLAIM`, the server already shows up in your account. Give it a name.
3. **Add library**:
   - **Movies** → folder `/data/media/movies`
   - **TV Shows** → folder `/data/media/tv`
4. **Settings → Library**: check *Scan my library automatically* (in case the Radarr/Sonarr notification fails).
5. **Settings → Remote Access**: enable it if you want your friends to watch from outside. Plex tells you whether port 32400 is reachable.

> Server not showing up? The claim expired. Stop Plex, delete `CONFIG_ROOT/plex`, get a new claim and start it again.

### How to get your Plex token (Wizarr needs it)

Open any movie in Plex Web → **⋯ → Get Info → View XML**. In the URL that opens, whatever follows `X-Plex-Token=` is your token. Treat it like a password.

## 3.8 Seerr (where everything is requested)

1. Open `http://IP:5055`.
2. Choose **Plex** as the media server and sign in with your Plex account. That account becomes the admin.
3. **Plex Settings**:
   - Server: click the search button and pick your server, or enter it by hand: Hostname `host.docker.internal` (or the Plex machine's IP), Port `32400`.
   - **Sync Libraries** → check Movies and TV Shows → **Start Scan**.
4. **Services → Add Radarr Server**:
   - Default Server: ✔
   - Hostname: `radarr` · Port: `7878` · API Key: Radarr's.
   - **Test** → choose the Quality Profile, Root Folder `/data/media/movies` and Minimum Availability `Released`.
   - Check **Enable Scan** → **Add Server**.
5. **Services → Add Sonarr Server**: same with `sonarr`, `8989`, `/data/media/tv` and check **Season Folders**.
6. **Users → Import Plex Users** to bring in your friends. For each one you can grant **Auto-Approve** or approve their requests yourself.

## 3.9 Bazarr (subtitles)

1. Open `http://IP:6767`. **Settings → General → Security**: set a username and password (Forms).
2. **Settings → Languages**: add your languages (for example Spanish, English), create a **Languages Profile** and set it as default for movies and shows.
3. **Settings → Providers**: add providers. **OpenSubtitles.com** (free account required) is a good start; for Latin American Spanish, **Subdivx** works well.
4. **Settings → Sonarr**: Address `sonarr`, Port `8989`, Sonarr's API Key → **Test** → **Save**.
5. **Settings → Radarr**: Address `radarr`, Port `7878`, Radarr's API Key → **Test** → **Save**.

No "path mapping" needed: every app sees the same `/data` path.

## 3.10 Wizarr (invite friends)

1. Open `http://IP:5690` and create the admin user.
2. **Settings → Media Servers → Add**: type **Plex**, URL `http://host.docker.internal:32400`, your Plex token.
3. **Invitations → Create**: choose libraries and expiration. You get a link to send to your friend: they create their Plex account, accept the invite and they're in.
4. (Optional) In Wizarr's settings you can add your Seerr link so your friend knows where to request things once they finish.

## 3.11 Cleanuparr (automatic cleanup)

Removes stalled downloads, ones without seeders, or ones with weird files (for example an `.exe` instead of a movie) from the queue, and asks Radarr/Sonarr to look for another release.

1. Open `http://IP:11011`.
2. **Download Clients**: add qBittorrent (`http://qbittorrent:8080`, username and password from 3.1). If you use Deluge, add it too.
3. **Arrs**: add Radarr (`http://radarr:7878` + API key) and Sonarr (`http://sonarr:8989` + API key).
4. Enable the rules you want one at a time (*Queue Cleaner* for stalled downloads, *Malware Blocker* for suspicious files). Start with the test option (*dry run*) if it has one, watch the logs for a few days, then turn it on for real.

## 3.12 Portainer

1. Open `https://IP:9443` (accept the self-signed certificate).
2. Create the admin **within the first 5 minutes**. If you miss it: `docker restart portainer`.
3. Choose the local environment: you'll see every container, its logs and a console from the browser.
4. If you split across machines, start the agent on each one (`docker compose -f portainer/agent.compose.yml up -d`) and add them under **Environments → Add environment → Docker Standalone → Agent** with `THAT-MACHINE-IP:9001`.

---

Next: [Test the flow end to end](04-test-the-flow.md).
