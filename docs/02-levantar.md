# 2. Levantar los stacks

## Opción A: todo en una máquina (recomendada para empezar)

```bash
./scripts/init.sh
nano nas-media/.env     # revisá PUID, PGID, TZ y rutas
nano nas-tools/.env
nano plex/.env          # lo mismo + PLEX_CLAIM
```

El `PLEX_CLAIM` lo sacás de <https://www.plex.tv/claim> (logueado con tu cuenta). **Vence a los 4 minutos**, así que copialo justo antes de levantar Plex.

```bash
(cd nas-media && docker compose up -d)
(cd nas-tools && docker compose up -d)
(cd plex      && docker compose up -d)
(cd portainer && docker compose up -d)
./scripts/check.sh
```

Tendrías que ver todo con ✔. La primera vez puede tardar unos minutos en bajar las imágenes y arrancar.

Como `nas-media` y `nas-tools` comparten la red de Docker `mediastack`, las apps se encuentran por nombre: desde Seerr, Radarr es `http://radarr:7878`. Plex es la excepción: corre en modo host, así que desde los contenedores se llega como `http://host.docker.internal:32400`.

## Opción B: repartido en varias máquinas

Así lo tengo armado yo, en Proxmox:

| Máquina (ejemplo) | Qué corre | IP de muestra |
|---|---|---|
| LXC `nas-media` | `nas-media` + agente de Portainer | `192.168.1.20` |
| LXC `nas-tools` | `nas-tools` + agente de Portainer | `192.168.1.21` |
| VM `plex` | `plex` | `192.168.1.22` |
| VM `portainer` | `portainer` | `192.168.1.23` |
| NAS (TrueNAS u otro) | Los discos, compartidos por NFS | `192.168.1.10` |

¿Por qué separar? Si se cae o se actualiza una parte, las otras siguen. Y Plex puede ir en la máquina con mejor CPU o GPU.

1. **La carpeta de datos.** `nas-media` necesita `DATA_ROOT` completa (torrents + media) y Plex necesita `DATA_ROOT/media`. Si están en máquinas distintas, compartí desde el NAS por NFS y montala **en la misma ruta** en las dos. Ejemplo de `/etc/fstab`:

   ```text
   192.168.1.10:/mnt/tank/data  /srv/mediastack/data  nfs  defaults,_netdev  0  0
   ```

   Torrents y biblioteca tienen que estar en **el mismo export**; si no, se pierden los hardlinks. `nas-tools` no necesita los datos.

2. **Prepará y levantá cada máquina con lo suyo:**

   ```bash
   # en nas-media
   ./scripts/init.sh nas-media
   (cd nas-media && docker compose up -d)
   docker compose -f portainer/agent.compose.yml up -d

   # en nas-tools
   ./scripts/init.sh nas-tools
   (cd nas-tools && docker compose up -d)
   docker compose -f portainer/agent.compose.yml up -d

   # en plex
   ./scripts/init.sh plex
   (cd plex && docker compose up -d)

   # en portainer
   (cd portainer && docker compose up -d)
   ```

3. **Usá IPs en vez de nombres** al conectar apps de máquinas distintas:

   | Desde | Hacia | Dirección |
   |---|---|---|
   | Seerr (nas-tools) | Radarr / Sonarr (nas-media) | `http://192.168.1.20:7878` / `:8989` |
   | Radarr / Sonarr (nas-media) | Jackett (nas-tools) | `http://192.168.1.21:9117/...` |
   | Jackett (nas-tools) | FlareSolverr (nas-tools) | `http://flaresolverr:8191` (misma máquina) |
   | Radarr / Sonarr, Seerr, Wizarr | Plex | `http://192.168.1.22:32400` |

4. Chequeá todo de una:

   ```bash
   MEDIA_HOST=192.168.1.20 TOOLS_HOST=192.168.1.21 PLEX_HOST=192.168.1.22 PORTAINER_HOST=192.168.1.23 ./scripts/check.sh
   ```

> Tip: poné IPs fijas (o reservas DHCP en el router) a cada máquina. Si cambian, se rompen todas las conexiones entre apps.

## Comandos útiles

```bash
docker compose ps                              # estado del stack
docker compose logs -f radarr                  # logs en vivo de una app
docker compose pull && docker compose up -d    # actualizar
docker compose down                            # apagar (no borra config ni datos)
```

También podés cargar cada `docker-compose.yml` como **Stack** en Portainer (*Stacks → Add stack → Web editor*, pegás el compose y cargás las variables del `.env` abajo). Así lo manejo yo: todo desde Portainer.

Siguiente: [Conectar todo](03-conectar.md).
