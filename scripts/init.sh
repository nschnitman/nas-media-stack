#!/usr/bin/env bash
# Prepara el equipo para levantar el stack:
#   - crea los .env a partir de los .env.example (si no existen)
#   - crea la red de Docker "mediastack"
#   - crea las carpetas de config y la estructura de /data
#   - deja los permisos bien (PUID/PGID, y uid 1000 para Seerr)
#
# Uso:  ./scripts/init.sh                      (todo en este equipo: nas-media, nas-tools y plex)
#       ./scripts/init.sh nas-media plex       (solo algunos, si los repartís en varios equipos)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
STACKS=("$@")
[ ${#STACKS[@]} -eq 0 ] && STACKS=(nas-media nas-tools plex)

SUDO=""
[ "$(id -u)" -ne 0 ] && SUDO="sudo"

declare -A APPS=(
  [nas-media]="radarr sonarr bazarr qbittorrent deluge cleanuparr"
  [nas-tools]="seerr jackett wizarr"
  [plex]="plex"
)

for stack in "${STACKS[@]}"; do
  [ -n "${APPS[$stack]+x}" ] || { echo "Stack desconocido: $stack (usá nas-media, nas-tools o plex)"; exit 1; }
  dir="$ROOT/$stack"
  if [ ! -f "$dir/.env" ]; then
    cp "$dir/.env.example" "$dir/.env"
    echo "✔ Creado $stack/.env (revisalo antes de levantar)"
  fi
done

# Red compartida (solo se usa si varios stacks corren en el mismo equipo)
if ! docker network inspect mediastack >/dev/null 2>&1; then
  docker network create mediastack >/dev/null
  echo "✔ Red mediastack creada"
else
  echo "✔ Red mediastack ya existía"
fi

for stack in "${STACKS[@]}"; do
  # Cada stack lee su propio .env (así no se mezclan valores entre stacks)
  (
    set -a
    # shellcheck disable=SC1090
    . "$ROOT/$stack/.env"
    set +a
    echo "→ $stack: PUID=$PUID PGID=$PGID CONFIG_ROOT=$CONFIG_ROOT ${DATA_ROOT:+DATA_ROOT=$DATA_ROOT}"

    for app in ${APPS[$stack]}; do
      $SUDO mkdir -p "$CONFIG_ROOT/$app"
      $SUDO chown "$PUID:$PGID" "$CONFIG_ROOT/$app"
    done

    if [ "$stack" = "nas-media" ]; then
      # Una sola carpeta para descargas y biblioteca: así funcionan los hardlinks.
      $SUDO mkdir -p \
        "$DATA_ROOT/torrents/movies" \
        "$DATA_ROOT/torrents/tv" \
        "$DATA_ROOT/media/movies" \
        "$DATA_ROOT/media/tv"
      $SUDO chown -R "$PUID:$PGID" "$DATA_ROOT"
      $SUDO chmod -R u=rwX,g=rwX,o=rX "$DATA_ROOT"
    fi

    if [ "$stack" = "plex" ]; then
      $SUDO mkdir -p "$PLEX_TRANSCODE_DIR"
      $SUDO chown "$PUID:$PGID" "$PLEX_TRANSCODE_DIR"
      [ -d "$DATA_ROOT/media" ] || echo "  ⚠ No existe $DATA_ROOT/media: si Plex va en otro equipo, montá la biblioteca ahí (ver docs/02-levantar.md)"
    fi

    if [ "$stack" = "nas-tools" ]; then
      # Seerr corre siempre como uid 1000 adentro del contenedor.
      $SUDO chown -R 1000:1000 "$CONFIG_ROOT/seerr"
    fi
  )
done

echo
echo "Listo. Ahora levantá cada stack:"
for stack in "${STACKS[@]}"; do
  echo "  (cd $stack && docker compose up -d)"
done
echo "  (cd portainer && docker compose up -d)   # en un solo equipo"
echo "Y después: ./scripts/check.sh"
