#!/usr/bin/env bash
# Prepares the machine to run the stack:
#   - creates the .env files from .env.example (if they don't exist)
#   - creates the "mediastack" Docker network
#   - creates the config folders and the /data layout
#   - sets the right permissions (PUID/PGID, and uid 1000 for Seerr)
#
# Usage:  ./scripts/init.sh                      (everything on this machine: nas-media, nas-tools and plex)
#         ./scripts/init.sh nas-media plex       (only some, if you split them across machines)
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
  [ -n "${APPS[$stack]+x}" ] || { echo "Unknown stack: $stack (use nas-media, nas-tools or plex)"; exit 1; }
  dir="$ROOT/$stack"
  if [ ! -f "$dir/.env" ]; then
    cp "$dir/.env.example" "$dir/.env"
    echo "✔ Created $stack/.env (review it before starting)"
  fi
done

# Shared network (only used when several stacks run on the same machine)
if ! docker network inspect mediastack >/dev/null 2>&1; then
  docker network create mediastack >/dev/null
  echo "✔ Network mediastack created"
else
  echo "✔ Network mediastack already exists"
fi

for stack in "${STACKS[@]}"; do
  # Each stack reads its own .env (so values don't leak between stacks)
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
      # A single folder for downloads and library: this is what makes hardlinks work.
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
      [ -d "$DATA_ROOT/media" ] || echo "  ⚠ $DATA_ROOT/media does not exist: if Plex runs on another machine, mount the library there (see docs/02-deploy.md)"
    fi

    if [ "$stack" = "nas-tools" ]; then
      # Seerr always runs as uid 1000 inside the container.
      $SUDO chown -R 1000:1000 "$CONFIG_ROOT/seerr"
    fi
  )
done

echo
echo "Done. Now start each stack:"
for stack in "${STACKS[@]}"; do
  echo "  (cd $stack && docker compose up -d)"
done
echo "  (cd portainer && docker compose up -d)   # on one machine only"
echo "Then run: ./scripts/check.sh"
