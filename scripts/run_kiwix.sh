#!/bin/bash
# Offline Library: launchd wrapper for kiwix-serve.
# Refuses to start unless the SSD guard passes and the library file exists.
# exec's kiwix-serve so launchd's SIGTERM reaches it directly on stop.
DIR="$(cd "$(dirname "$0")" && pwd)"
. "$DIR/ssd_guard.sh"
LIB="$OL_ROOT/zim/library.xml"
if ! ssd_guard; then
  echo "$(date '+%F %T') run_kiwix: not starting (SSD guard failed)" >&2
  exit 3
fi
if [ ! -f "$LIB" ]; then
  echo "$(date '+%F %T') run_kiwix: not starting ($LIB missing)" >&2
  exit 3
fi
echo "$(date '+%F %T') run_kiwix: starting kiwix-serve on 127.0.0.1:8090"
exec "$HOME/OfflineLibrary/bin/kiwix/kiwix-serve" \
  --address=127.0.0.1 --port=8090 \
  --library "$LIB" --monitorLibrary \
  --threads=2 --blockexternal --nodatealiases --skipInvalid
