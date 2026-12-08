# 1. Preparar el equipo

## Qué necesitás

- Una máquina Linux siempre prendida: un NAS (TrueNAS, Unraid, Synology con Docker), una VM o un LXC en Proxmox, o una mini PC.
- **Docker** y **Docker Compose v2** (`docker compose version` tiene que responder).
- Disco: lo que quieras guardar. La config de todas las apps junta ocupa pocos GB (la de Plex es la que más crece, por las miniaturas).
- Una cuenta gratis de [Plex](https://www.plex.tv).

> En Mac o Windows con Docker Desktop **no** anda bien Plex en `network_mode: host`. Usá Linux.

### Instalar Docker (Debian/Ubuntu)

```bash
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker $USER   # salí y volvé a entrar para que tome el grupo
```

### Si usás un LXC de Proxmox

Docker adentro de un LXC necesita *nesting*: en Proxmox, **LXC → Options → Features → Nesting ✔** (o `pct set <ID> --features nesting=1`). Los discos del NAS se los pasás al LXC como *mount point* (`pct set <ID> -mp0 /mnt/tu-disco,mp=/srv/mediastack/data`).

## Elegir usuario y rutas

Todas las apps tienen que escribir con **el mismo usuario**; si no, una descarga y otra no la puede mover.

```bash
id
# uid=1000(usuario) gid=1000(usuario) ...
```

Esos números van en `PUID` y `PGID` de todos los `.env`.

Las rutas por defecto son:

| Variable | Valor de muestra | Qué guarda |
|---|---|---|
| `CONFIG_ROOT` | `/srv/mediastack/config` | Config y bases de datos de cada app |
| `DATA_ROOT` | `/srv/mediastack/data` | Descargas **y** biblioteca, juntas |
| `PLEX_TRANSCODE_DIR` | `/srv/mediastack/transcode` | Temporales de Plex |

Si tus discos están en otro lado (por ejemplo `/mnt/tank/data`), cambiá las rutas en los `.env`. Lo único que importa es que **`DATA_ROOT` sea la misma en `nas-media` y en `plex`**.

## La estructura de `/data`

`init.sh` la crea sola:

```text
/srv/mediastack/data
├── torrents          ← donde descargan qBittorrent y Deluge
│   ├── movies
│   └── tv
└── media             ← lo que ve Plex
    ├── movies
    └── tv
```

¿Por qué todo bajo una misma carpeta? Porque así Radarr y Sonarr pueden "mover" el archivo de `torrents` a `media` con un **hardlink**: es instantáneo, no ocupa el doble y el torrent sigue compartiéndose. Si `torrents` y `media` estuvieran en discos o montajes distintos, cada peli ocuparía el doble. Más en los [tips](tips-nico.md).

## Correr el script de preparación

```bash
./scripts/init.sh                 # todo en esta máquina
./scripts/init.sh nas-media       # o solo lo que va en esta máquina
```

Hace esto:

1. Copia `.env.example` → `.env` en cada stack (si no existe).
2. Crea la red de Docker `mediastack`, que comparten los stacks cuando corren en la misma máquina.
3. Crea las carpetas de config y la estructura de `/data`.
4. Les da permisos a `PUID:PGID` (y a Seerr, que siempre corre como uid 1000).

Usa `sudo` si hace falta para crear carpetas en `/srv`.

Siguiente: [Levantar los stacks](02-levantar.md).
