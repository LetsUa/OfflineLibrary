#!/bin/bash
# Offline Library: SSD guard. Source this file, then call `ssd_guard || exit 3`.
# Succeeds only if the expected external volume is mounted (by UUID) and the
# library marker file exists. Never creates anything.
OL_VOLUME="/Volumes/WorkSpace1T"
OL_VOLUME_UUID="976D912F-85D8-4D2A-B8DC-B936DB912954"
OL_ROOT="$OL_VOLUME/Library"
OL_MARKER="$OL_ROOT/.library-data-root"

ssd_guard() {
  if ! /sbin/mount | /usr/bin/grep -q " on $OL_VOLUME (apfs"; then
    echo "$(date '+%F %T') ssd_guard: $OL_VOLUME is not mounted" >&2; return 1
  fi
  local uuid
  uuid=$(/usr/sbin/diskutil info "$OL_VOLUME" 2>/dev/null | /usr/bin/awk -F': *' '/Volume UUID/{print $2}')
  if [ "$uuid" != "$OL_VOLUME_UUID" ]; then
    echo "$(date '+%F %T') ssd_guard: volume UUID mismatch (got '${uuid:-none}')" >&2; return 1
  fi
  if [ ! -f "$OL_MARKER" ]; then
    echo "$(date '+%F %T') ssd_guard: marker $OL_MARKER missing" >&2; return 1
  fi
  return 0
}
