#!/bin/bash
# Offline Library: launchd wrapper for Caddy (portal, documents, maps).
# Refuses to start unless the SSD guard passes. exec's Caddy so launchd's SIGTERM reaches it.
DIR="$(cd "$(dirname "$0")" && pwd)"
. "$DIR/ssd_guard.sh"
CONF="$HOME/OfflineLibrary/config/Caddyfile"
if ! ssd_guard; then
  echo "$(date '+%F %T') run_caddy: not starting (SSD guard failed)" >&2
  exit 3
fi
export XDG_CONFIG_HOME="$HOME/OfflineLibrary/caddy-home/config"
export XDG_DATA_HOME="$HOME/OfflineLibrary/caddy-home/data"
echo "$(date '+%F %T') run_caddy: starting Caddy on 127.0.0.1:8095"
exec "$HOME/OfflineLibrary/bin/caddy-2.11.7/caddy" run --config "$CONF" --adapter caddyfile
