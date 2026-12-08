# 4. Probar el flujo de punta a punta

Elegí una peli chica y vieja (menos de 2 GB, que tengas derecho a bajar). Vas a seguirla por cada paso.

| # | Dónde mirar | Qué tendrías que ver |
|---|---|---|
| 1 | **Seerr** → buscá la peli → **Request** | El pedido queda en *Requests* como "Approved" (si sos admin se aprueba solo). |
| 2 | **Radarr** → *Movies* | La peli aparece agregada. En *Activity → Queue* empieza la búsqueda. |
| 3 | **Radarr** → *Activity → History* | "Grabbed": encontró un release en Jackett y lo mandó al cliente. |
| 4 | **qBittorrent** | El torrent bajando, en la categoría `movies`, en `/data/torrents/movies`. |
| 5 | **Radarr** → *History* | "Imported": la movió a `/data/media/movies/Nombre (Año)/`. |
| 6 | **Plex** | La peli aparece en Películas (en segundos si configuraste *Connect → Plex*). |
| 7 | **Seerr** | El pedido cambia a **Available**. |
| 8 | **Bazarr** → *Movies* | Los subtítulos se bajan solos en unos minutos. |

## Confirmar que funcionó el hardlink

En el host:

```bash
ls -li /srv/mediastack/data/torrents/movies/*/*.mkv /srv/mediastack/data/media/movies/*/*.mkv
```

Si el primer número (el *inode*) es **el mismo** en los dos archivos, es un hardlink: el archivo existe una sola vez en disco. Si es distinto, se copió (y ocupa el doble): revisá [problemas comunes](05-problemas-comunes.md#ocupa-el-doble--no-hace-hardlink).

## Si se trabó en algún paso

| Se trabó en | Mirá |
|---|---|
| 1 → 2 | Seerr → Settings → Services: que Radarr esté como *Default* y el test dé OK. |
| 2 → 3 | Radarr → *Settings → Indexers*: test. Jackett: que el indexer responda. Logs de FlareSolverr. |
| 3 → 4 | Radarr → *Settings → Download Clients*: test. Que exista la categoría `movies`. |
| 4 → 5 | Radarr → *Activity → Queue*: suele ser un error de permisos o de rutas. |
| 5 → 6 | Que la biblioteca de Plex apunte a `/data/media/movies`. Escaneá a mano. |
| 6 → 7 | Seerr → Settings → Plex: que esté tildada la biblioteca y corré un scan. |

Siguiente: [Problemas comunes](05-problemas-comunes.md).
