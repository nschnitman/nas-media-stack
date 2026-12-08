# 5. Problemas comunes

## Un contenedor no levanta o se reinicia en loop

```bash
docker ps -a --filter status=exited
docker logs --tail 50 <contenedor>
```

Casi siempre es una de dos: permisos de la carpeta de config o una variable vacía en `.env`. Validá el compose con:

```bash
docker compose config >/dev/null && echo "compose OK"
```

## `network mediastack declared as external, but could not be found`

Te faltó correr `./scripts/init.sh` en esa máquina, o creá la red a mano:

```bash
docker network create mediastack
```

## Permission denied / "Folder is not writable by user"

Las carpetas tienen que ser del mismo `PUID:PGID` que pusiste en `.env`:

```bash
sudo chown -R 1000:1000 /srv/mediastack/data /srv/mediastack/config
sudo chown -R 1000:1000 /srv/mediastack/config/seerr
```

(cambiá `1000:1000` por los tuyos)

En un LXC de Proxmox *unprivileged*, el uid 1000 de adentro es el 101000 de afuera: si los discos vienen de un mount point del host, dales permisos a ese uid en el host (o usá un LXC privileged para el que maneja archivos).

## Ocupa el doble / no hace hardlink

- `torrents` y `media` tienen que estar en **el mismo disco / montaje / export NFS**.
- En Radarr y Sonarr: *Settings → Media Management → Show Advanced → Use Hardlinks instead of Copy*.
- Todas las apps tienen que montar la carpeta completa como `/data` (no `/downloads` por un lado y `/movies` por el otro).
- En Unraid con cache pools, mirá la [guía de TRaSH](https://trash-guides.info/File-and-Folder-Structure/Hardlinks-and-Instant-Moves/).

## Radarr dice "Import failed, path does not exist"

El cliente de torrents y Radarr ven la descarga en rutas distintas. En este repo los dos ven `/data/torrents/...`, así que revisá que no hayas cambiado los volúmenes y que la categoría de qBittorrent apunte a `/data/torrents/movies`.

## Jackett: indexer con "Cloudflare" o "challenge"

- Fijate que en Jackett esté cargado `http://flaresolverr:8191` como FlareSolverr API URL.
- `docker logs flaresolverr` para ver si está resolviendo.
- Algunos sitios cambian seguido: probá otro indexer.

## Seerr no encuentra Plex

- Desde el contenedor, Plex es `host.docker.internal:32400` si está en la misma máquina (no `localhost`), o la IP de la máquina de Plex si está en otra.
- Probalo: `docker exec seerr wget -qO- http://host.docker.internal:32400/identity`.
- Si tenés firewall en el host (ufw), permití el 32400 desde la red de Docker.

## Plex no aparece en mi cuenta

El `PLEX_CLAIM` dura 4 minutos. Bajá Plex, borrá `CONFIG_ROOT/plex`, sacá un claim nuevo y volvé a levantar:

```bash
cd plex
docker compose down
sudo rm -rf /srv/mediastack/config/plex
nano .env   # nuevo PLEX_CLAIM
docker compose up -d
```

## Portainer: "Your Portainer instance timed out"

No creaste el admin en los primeros 5 minutos: `docker restart portainer` y entrá de nuevo.

## qBittorrent: no sé la contraseña

```bash
docker logs qbittorrent 2>&1 | grep -i password
```

Si ya la cambiaste y te la olvidaste: bajá el contenedor, borrá las líneas `WebUI\Password_PBKDF2` de `CONFIG_ROOT/qbittorrent/qBittorrent/qBittorrent.conf` y volvé a levantarlo: genera una temporal nueva.

## Después de un corte de luz no anda nada

Ver el tip ["Después de un corte de luz"](tips-nico.md#después-de-un-corte-de-luz-revisá-los-exited).
