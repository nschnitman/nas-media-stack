#!/usr/bin/env bash
# Checks that every service answers on its port.
# Usage:  ./scripts/check.sh                       (everything on this machine)
#         MEDIA_HOST=192.168.1.20 TOOLS_HOST=192.168.1.21 PLEX_HOST=192.168.1.22 ./scripts/check.sh
MEDIA_HOST="${MEDIA_HOST:-localhost}"
TOOLS_HOST="${TOOLS_HOST:-localhost}"
PLEX_HOST="${PLEX_HOST:-localhost}"
PORTAINER_HOST="${PORTAINER_HOST:-localhost}"

FAIL=0
check() {
  local name="$1" url="$2" code
  code=$(curl -sk -o /dev/null -m 5 -w '%{http_code}' "$url")
  if [[ "$code" =~ ^(200|301|302|303|307|401)$ ]]; then
    printf '  ✔ %-13s %s\n' "$name" "$url"
  else
    printf '  ✘ %-13s %s  (response: %s)\n' "$name" "$url" "${code:-none}"
    FAIL=1
  fi
}

echo "nas-media ($MEDIA_HOST)"
check radarr       "http://$MEDIA_HOST:7878"
check sonarr       "http://$MEDIA_HOST:8989"
check bazarr       "http://$MEDIA_HOST:6767"
check qbittorrent  "http://$MEDIA_HOST:8080"
check deluge       "http://$MEDIA_HOST:8112"
check cleanuparr   "http://$MEDIA_HOST:11011"
echo "nas-tools ($TOOLS_HOST)"
check seerr        "http://$TOOLS_HOST:5055"
check jackett      "http://$TOOLS_HOST:9117"
check flaresolverr "http://$TOOLS_HOST:8191"
check wizarr       "http://$TOOLS_HOST:5690"
echo "plex ($PLEX_HOST)"
check plex         "http://$PLEX_HOST:32400/identity"
echo "portainer ($PORTAINER_HOST)"
check portainer    "https://$PORTAINER_HOST:9443"

echo
if [ "$FAIL" -eq 0 ]; then
  echo "Everything is up."
else
  echo "Something is not answering. Check the logs:  docker logs --tail 50 <container>"
  echo "And whether it stopped:                      docker ps -a --filter status=exited"
fi
exit "$FAIL"
