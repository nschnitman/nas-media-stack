# 💡 Tips de Nico

Cosas que aprendí armando y manteniendo este stack en casa. Ninguna es obligatoria, pero te ahorran dolores de cabeza.

## Armado

### Una sola carpeta `/data` para todo
En mi primer armado tenía las descargas y la biblioteca montadas por separado (`/downloads` por un lado, `/movies` por otro). Resultado: Radarr **copia** cada peli en vez de hacer un hardlink, y cada una ocupa el doble hasta que se borra el torrent. Este repo ya viene corregido: todos montan la misma carpeta como `/data`. No lo cambies.

### Separá por rol
Yo lo tengo en Proxmox: un LXC `nas-media` (lo que toca archivos), un LXC `nas-tools` (lo que pide y busca, sin acceso a los discos), una VM para Plex y otra para Portainer. Si actualizo Seerr y se rompe, Plex sigue andando. Para empezar, igual, ponelo todo en una sola máquina: después se separa fácil.

### Manejá todo desde Portainer
Un Portainer central y un agente en cada máquina. Ves logs, reiniciás y actualizás todo desde el navegador, sin entrar por SSH.

### IPs fijas
Dale IP fija (o reserva DHCP en el router) a cada máquina. Si una cambia de IP, se rompen todas las conexiones entre apps y no te das cuenta hasta que un pedido no llega.

## Seguridad

### No abras puertos de más en el router
Los únicos que pueden ir abiertos son Plex (32400) y, si querés, el puerto de torrents. **Nunca** abras Radarr, Sonarr, qBittorrent, Deluge, Jackett ni Portainer a internet. Yo hice limpieza de reenvíos en el router y encontré cosas que ya ni usaba: revisalo cada tanto.

### Si tus amigos piden desde afuera, que sea solo Seerr
Publicá Seerr (y Wizarr para las invitaciones) detrás de un reverse proxy con HTTPS, por ejemplo Nginx Proxy Manager o Cloudflare Tunnel. Para entrar vos a todo lo demás desde afuera, usá una VPN tipo [Tailscale](https://tailscale.com).

### Contraseña en todo, aunque sea la red de casa
Radarr, Sonarr, Bazarr y Jackett: autenticación **Forms**. qBittorrent y Deluge: cambiá la contraseña por defecto el primer día.

### Las API keys son contraseñas
Guardalas en un gestor de contraseñas. No las mandes por WhatsApp ni las subas a un repo. Este repo tiene un `.gitignore` que deja afuera los `.env`: si lo forkeás, no lo saques.

## Mantenimiento

### Después de un corte de luz, revisá los `Exited`
Me pasó: después de un corte, algunos contenedores quedan en `Exited (255)` y no vuelven solos, aunque tengan `restart: unless-stopped`. Y un contenedor creado sin política de reinicio (me pasó con Wizarr) queda caído para siempre sin que nadie se entere.

```bash
docker ps -a --filter status=exited
docker inspect -f '{{.Name}} → {{.HostConfig.RestartPolicy.Name}}' $(docker ps -aq)
docker start <contenedor>
```

Si usás Proxmox, recorré cada LXC/VM. `./scripts/check.sh` te dice en un segundo qué no responde.

### Actualizá a mano, no a ciegas
`docker compose pull && docker compose up -d` cuando tengas un rato para mirar que todo siga andando. Si una versión nueva rompe algo, fijá la anterior en el compose (`image: lscr.io/linuxserver/radarr:5.x.x`) hasta que lo arreglen. Herramientas que actualizan solas a la noche (tipo Watchtower) te despiertan con todo roto.

### Backups de la config
Lo valioso no son las pelis (se vuelven a bajar), es la config: perfiles, indexers, usuarios, historial. Radarr y Sonarr hacen backups solos (*System → Backup*). Para el resto: apagá el stack y copiá `CONFIG_ROOT`.

```bash
(cd nas-media && docker compose down)
sudo tar czf ~/backup-mediastack-$(date +%F).tgz /srv/mediastack/config
(cd nas-media && docker compose up -d)
```

### Cleanuparr: primero mirá, después borrá
Arrancá cada regla en modo prueba y mirá los logs unos días antes de dejar que borre cosas.

### Si venís de Overseerr
Seerr es la continuación de Overseerr y Jellyseerr. Yo migré y dejé el Overseerr viejo apagado. Antes de borrar la config vieja, leé la [guía de migración de Seerr](https://docs.seerr.dev) y guardá una copia.

## Proxmox

### Placa de red Intel que se cuelga con mucho tráfico
Algunas placas Intel (driver `e1000e`) se cuelgan bajo carga, y los torrents generan mucha. Si ves `Detected Hardware Unit Hang` en `dmesg` del host, desactivá el offloading:

```bash
ethtool -K eno1 tso off gso off   # cambiá eno1 por tu placa
```

Para que quede fijo, agregalo como `post-up` en `/etc/network/interfaces`.

### Docker en LXC
Activá *nesting* en el LXC. Si el LXC es *unprivileged*, ojo con los permisos de los discos que le pasás desde el host (ver [problemas comunes](05-problemas-comunes.md#permission-denied--folder-is-not-writable-by-user)).

## Mejoras para cuando ya ande

- **[Prowlarr](https://prowlarr.com)** en vez de Jackett: cargás los indexers una vez y los sincroniza solo con Radarr y Sonarr.
- **[Recyclarr](https://recyclarr.dev)**: aplica los perfiles de calidad de [TRaSH Guides](https://trash-guides.info) sin hacerlo a mano.
- **Calidad pensando en tus amigos**: si ven desde afuera, un 4K remux de 60 GB obliga a Plex a transcodificar. Un 1080p bien comprimido anda mejor para todos.
- **Subtítulos en castellano**: en Bazarr, Subdivx suele tener los mejores para el Río de la Plata.
- **VPN para los torrents**: si te preocupa, poné qBittorrent detrás de [Gluetun](https://github.com/qdm12/gluetun).
- **Transcodificación por hardware**: con Plex Pass y una CPU Intel con QuickSync, descomentá `/dev/dri` en `plex/docker-compose.yml`.
