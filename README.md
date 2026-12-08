# nas-media-stack

Tu propio "Netflix casero": alguien pide una peli o serie en **Seerr** y, sin tocar nada más, aparece en **Plex** con subtítulos.

Son cuatro composes de Docker, listos para copiar y levantar:

| Carpeta | Qué tiene | Para qué |
|---|---|---|
| [`nas-media`](nas-media/) | Radarr, Sonarr, Bazarr, qBittorrent, Deluge, Cleanuparr | Descargar y ordenar los archivos |
| [`nas-tools`](nas-tools/) | Seerr, Jackett, FlareSolverr, Wizarr | Pedir, buscar e invitar |
| [`plex`](plex/) | Plex | Reproducir |
| [`portainer`](portainer/) | Portainer (+ agente) | Manejar todos los contenedores desde el navegador |

Podés correr todo en una sola máquina (lo más simple) o repartirlo en varias, por ejemplo un LXC para `nas-media`, otro para `nas-tools` y una VM para Plex.

## El flujo

```mermaid
flowchart LR
    U([Amigo]) -->|pide una peli| S[Seerr]
    S -->|pelis| R[Radarr]
    S -->|series| SO[Sonarr]
    R & SO -->|buscan en| J[Jackett]
    J -.->|si hay Cloudflare| F[FlareSolverr]
    R & SO -->|mandan el torrent| Q[qBittorrent / Deluge]
    Q -->|descarga en /data/torrents| D[(/data)]
    R & SO -->|importan con hardlink a /data/media| D
    C[Cleanuparr] -.->|saca descargas trabadas| Q
    R & SO -->|avisan| P[Plex]
    B[Bazarr] -->|baja subtítulos| D
    P -->|"disponible ✔"| S
    W[Wizarr] -->|invita amigos| P
```

## Arranque rápido (todo en una máquina)

Necesitás Linux con Docker y Docker Compose (un NAS, una VM, un LXC o una mini PC).

```bash
git clone <url-de-este-repo> nas-media-stack
cd nas-media-stack
./scripts/init.sh          # crea los .env, carpetas, permisos y la red
```

Revisá los `.env` de `nas-media`, `nas-tools` y `plex` (rutas, PUID/PGID, zona horaria). Sacá tu `PLEX_CLAIM` de <https://www.plex.tv/claim> y pegalo en `plex/.env`. Después:

```bash
(cd nas-media && docker compose up -d)
(cd nas-tools && docker compose up -d)
(cd plex      && docker compose up -d)
(cd portainer && docker compose up -d)
./scripts/check.sh
```

Con todo arriba, seguí la guía para conectar las piezas.

## Guía paso a paso

1. [Preparar el equipo](docs/01-preparar-host.md)
2. [Levantar los stacks](docs/02-levantar.md) (en una máquina o repartido)
3. [Conectar todo](docs/03-conectar.md): la parte importante
4. [Probar el flujo de punta a punta](docs/04-probar-el-flujo.md)
5. [Problemas comunes](docs/05-problemas-comunes.md)
6. 💡 [Tips de Nico](docs/tips-nico.md)

## Puertos

| Servicio | Stack | Puerto | URL |
|---|---|---|---|
| Radarr | nas-media | 7878 | `http://IP:7878` |
| Sonarr | nas-media | 8989 | `http://IP:8989` |
| Bazarr | nas-media | 6767 | `http://IP:6767` |
| qBittorrent | nas-media | 8080 | `http://IP:8080` |
| Deluge | nas-media | 8112 | `http://IP:8112` |
| Cleanuparr | nas-media | 11011 | `http://IP:11011` |
| Seerr | nas-tools | 5055 | `http://IP:5055` |
| Jackett | nas-tools | 9117 | `http://IP:9117` |
| FlareSolverr | nas-tools | 8191 | (sin interfaz, solo API) |
| Wizarr | nas-tools | 5690 | `http://IP:5690` |
| Plex | plex | 32400 | `http://IP:32400/web` |
| Portainer | portainer | 9443 | `https://IP:9443` |

## Qué NO tiene este repo

Ningún `.env` real, ninguna API key, ningún usuario ni contraseña, ninguna IP real. Todo lo que ves en los `.env.example` y en la guía es de muestra. Las claves de cada app se generan solas la primera vez que la levantás, y las copiás a mano de una a otra siguiendo la guía.

## Aviso

Esto es una herramienta para organizar tu propia biblioteca. Usala con contenido que tengas derecho a descargar y compartir, y respetá las leyes de tu país.
