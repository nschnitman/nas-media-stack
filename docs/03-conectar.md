# 3. Conectar todo

Este es el orden que conviene: primero lo que descarga, después lo que busca, después lo que pide. Cada app genera su propia **API key**: la copiás de una y la pegás en la otra.

> `IP` = la IP de la máquina (por ejemplo `192.168.1.20`). Los nombres como `radarr`, `jackett` o `host.docker.internal` funcionan cuando todo corre en la misma máquina. Si lo repartiste, reemplazalos por IPs según la tabla de la [opción B](02-levantar.md#opción-b-repartido-en-varias-máquinas).

Anotá en un lugar seguro (un gestor de contraseñas) cada usuario, contraseña y API key que vayas creando. **No los subas a ningún repo.**

---

## 3.1 qBittorrent (cliente principal)

1. La primera vez genera una contraseña temporal. Buscala en los logs:

   ```bash
   docker logs qbittorrent 2>&1 | grep -i password
   ```

2. Entrá a `http://IP:8080` con `admin` y esa contraseña.
3. **Herramientas → Opciones → Web UI**: poné tu usuario y contraseña definitivos.
4. **Opciones → Descargas**:
   - Modo de gestión de torrents por defecto: **Automático**.
   - Ruta de guardado por defecto: `/data/torrents`.
5. **Opciones → Conexión**: puerto de entrada `6881` (el de `QBIT_TORRENT_PORT`) y destildá UPnP.
6. En el panel izquierdo, **Categorías → clic derecho → Agregar categoría**:
   - `movies` → ruta `/data/torrents/movies`
   - `tv` → ruta `/data/torrents/tv`

## 3.2 Deluge (opcional, segundo cliente)

Usá **uno** como principal. Deluge sirve si ya lo conocés o querés separar trackers privados.

1. Entrá a `http://IP:8112`. Contraseña por defecto: `deluge`. Cambiala cuando te la pida.
2. **Connection Manager**: conectate al daemon `127.0.0.1:58846`.
3. **Preferences → Downloads**: carpeta `/data/torrents`.
4. **Preferences → Network**: destildá "Use Random Port" y poné `6882` (el de `DELUGE_TORRENT_PORT`).
5. **Preferences → Plugins**: activá **Label**. Radarr y Sonarr crean las etiquetas solas.

## 3.3 FlareSolverr

No tiene interfaz. Solo tiene que estar corriendo:

```bash
curl http://IP:8191
# {"msg": "FlareSolverr is ready!", ...}
```

## 3.4 Jackett (indexers)

1. Entrá a `http://IP:9117`.
2. Abajo de todo, en **Jackett Configuration**:
   - **Admin password**: poné una.
   - **FlareSolverr API URL**: `http://flaresolverr:8191` → **Apply server settings**.
3. **+ Add indexer**: agregá los indexers que uses. Probalos con el botón de la llave ("Test").
4. Arriba a la derecha copiá la **API Key**.
5. En cada indexer, **Copy Torznab Feed** te da la URL que va en Radarr y Sonarr. Tiene esta forma:

   ```text
   http://jackett:9117/api/v2.0/indexers/NOMBRE-DEL-INDEXER/results/torznab/
   ```

   Si Jackett está en otra máquina que Radarr/Sonarr, cambiá `jackett` por su IP. Para que el botón ya te dé la URL correcta, cargá esa dirección en **Jackett Configuration → Base URL override**.

> ¿Muchos indexers? Mirá [Prowlarr](https://prowlarr.com) en los [tips](tips-nico.md): los sincroniza solo con Radarr y Sonarr.

## 3.5 Radarr (películas)

1. Entrá a `http://IP:7878`. Te pide crear autenticación: elegí **Forms (Login Page)**, usuario y contraseña.
2. **Settings → Media Management**:
   - Tildá **Rename Movies**.
   - Arriba, **Show Advanced** → en *Importing*, tildá **Use Hardlinks instead of Copy**.
   - **Root Folders → Add Root Folder**: `/data/media/movies`.
3. **Settings → Download Clients → +**:
   - **qBittorrent**: Host `qbittorrent`, Port `8080`, usuario y contraseña de 3.1, Category `movies`. **Test** → **Save**.
   - (Opcional) **Deluge**: Host `deluge`, Port `8112`, contraseña de 3.2, Category `movies`.
4. **Settings → Indexers → + → Torznab**:
   - URL: la de Jackett (3.4).
   - API Key: la de Jackett.
   - Categories: dejá las de películas (2000…).
   - **Test** → **Save**. Repetí por cada indexer.
5. **Settings → Connect → + → Plex Media Server**: Host `host.docker.internal`, Port `32400`, **Authenticate with Plex.tv**. Así Plex escanea apenas termina una importación.
6. **Settings → General**: copiá la **API Key** (la necesitan Seerr y Bazarr).

## 3.6 Sonarr (series)

Igual que Radarr, cambiando:

| | Radarr | Sonarr |
|---|---|---|
| URL | `http://IP:7878` | `http://IP:8989` |
| Root folder | `/data/media/movies` | `/data/media/tv` |
| Categoría qBittorrent | `movies` | `tv` |
| Categorías Torznab | películas (2000…) | TV (5000…) |
| Renombrar | Rename Movies | Rename Episodes |

No te olvides de **Use Hardlinks instead of Copy**, la conexión a Plex y de copiar la **API Key**.

## 3.7 Plex

1. Entrá a `http://IP:32400/web` **desde la misma red** (la primera vez Plex solo deja configurar desde la LAN).
2. Si usaste `PLEX_CLAIM`, el servidor ya aparece en tu cuenta. Ponele un nombre.
3. **Agregar biblioteca**:
   - **Películas** → carpeta `/data/media/movies`
   - **Series** → carpeta `/data/media/tv`
4. **Configuración → Biblioteca**: tildá *Analizar mi biblioteca automáticamente* (por si falla el aviso de Radarr/Sonarr).
5. **Configuración → Acceso remoto**: si querés que tus amigos vean desde afuera, activalo. Plex te dice si el puerto 32400 llega.

> ¿El servidor no aparece? El claim venció. Bajá Plex, borrá `CONFIG_ROOT/plex`, sacá un claim nuevo y volvé a levantar.

### Cómo sacar tu token de Plex (lo pide Wizarr)

Abrí cualquier peli en Plex Web → **⋯ → Obtener información → Ver XML**. En la URL que se abre, lo que sigue a `X-Plex-Token=` es tu token. Tratalo como una contraseña.

## 3.8 Seerr (donde se pide todo)

1. Entrá a `http://IP:5055`.
2. Elegí **Plex** como servidor de medios e iniciá sesión con tu cuenta de Plex. Esa cuenta queda como admin.
3. **Plex Settings**:
   - Server: tocá el botón de buscar y elegí tu servidor, o cargalo a mano: Hostname `host.docker.internal` (o la IP de la máquina de Plex), Port `32400`.
   - **Sync Libraries** → tildá Películas y Series → **Start Scan**.
4. **Services → Add Radarr Server**:
   - Default Server: ✔
   - Hostname: `radarr` · Port: `7878` · API Key: la de Radarr.
   - **Test** → elegí Quality Profile, Root Folder `/data/media/movies` y Minimum Availability `Released`.
   - Tildá **Enable Scan** → **Add Server**.
5. **Services → Add Sonarr Server**: lo mismo con `sonarr`, `8989`, `/data/media/tv` y tildá **Season Folders**.
6. **Users → Import Plex Users** para traer a tus amigos. En cada uno podés darles **Auto-Approve** o dejar que vos apruebes los pedidos.

## 3.9 Bazarr (subtítulos)

1. Entrá a `http://IP:6767`. **Settings → General → Security**: poné usuario y contraseña (Forms).
2. **Settings → Languages**: agregá los idiomas (por ejemplo Spanish, English), creá un **Languages Profile** y marcalo como default para películas y series.
3. **Settings → Providers**: agregá proveedores. Para español rioplatense andan bien **Subdivx** y **OpenSubtitles.com** (este pide cuenta gratis).
4. **Settings → Sonarr**: Address `sonarr`, Port `8989`, API Key de Sonarr → **Test** → **Save**.
5. **Settings → Radarr**: Address `radarr`, Port `7878`, API Key de Radarr → **Test** → **Save**.

No hace falta "path mapping": todos ven la misma ruta `/data`.

## 3.10 Wizarr (invitar amigos)

1. Entrá a `http://IP:5690` y creá el usuario admin.
2. **Settings → Media Servers → Add**: tipo **Plex**, URL `http://host.docker.internal:32400`, tu token de Plex.
3. **Invitations → Create**: elegí bibliotecas y vencimiento. Te da un link para mandarle a tu amigo: se crea la cuenta de Plex, acepta la invitación y queda adentro.
4. (Opcional) En la configuración de Wizarr podés poner el link de Seerr para que, al terminar, tu amigo sepa dónde pedir cosas.

## 3.11 Cleanuparr (limpieza automática)

Saca de la cola las descargas trabadas, sin semillas o con archivos raros (por ejemplo un `.exe` en vez de una peli) y le pide a Radarr/Sonarr que busquen otro release.

1. Entrá a `http://IP:11011`.
2. **Download Clients**: agregá qBittorrent (`http://qbittorrent:8080`, usuario y contraseña de 3.1). Si usás Deluge, agregalo también.
3. **Arrs**: agregá Radarr (`http://radarr:7878` + API key) y Sonarr (`http://sonarr:8989` + API key).
4. Activá de a una las reglas que quieras (*Queue Cleaner* para trabadas, *Malware Blocker* para archivos sospechosos). Arrancá con la opción de prueba (*dry run*) si la tiene, mirá los logs unos días y después activala en serio.

## 3.12 Portainer

1. Entrá a `https://IP:9443` (aceptá el certificado autofirmado).
2. Creá el admin **en los primeros 5 minutos**. Si se te pasa: `docker restart portainer`.
3. Elegí el entorno local: vas a ver todos los contenedores, logs y consolas desde el navegador.
4. Si repartiste en varias máquinas, en cada una levantá el agente (`docker compose -f portainer/agent.compose.yml up -d`) y agregalas en **Environments → Add environment → Docker Standalone → Agent** con `IP-de-esa-máquina:9001`.

---

Siguiente: [Probar el flujo de punta a punta](04-probar-el-flujo.md).
