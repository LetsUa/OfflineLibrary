#!/bin/bash
# Offline Library: download and verify ZIM files listed in a URL file.
# Usage: download_zims.sh <urls-file>
# - Writes only under /Volumes/WorkSpace1T/Library/zim (SSD guard before every file).
# - Skips files that already exist with the official SHA-256.
# - Downloads to <file>.part from a fast mirror, resumes, verifies, then renames.
# - Stops if AntColony health turns unhealthy or system free memory drops below 20%.
set -u
DIR="$(cd "$(dirname "$0")" && pwd)"
. "$DIR/ssd_guard.sh"
URLS="${1:?usage: download_zims.sh <urls-file>}"
ZIM="$OL_ROOT/zim"
MANIFEST="$OL_ROOT/manifests/zim-manifest.tsv"
MIRRORS="https://mirrors.dotsrc.org/kiwix https://ftp.nluug.nl/pub/kiwix"
RATE="20M"
log() { echo "$(date '+%F %T') $*"; }

health_ok() {
  local free
  free=$(/usr/bin/memory_pressure 2>/dev/null | /usr/bin/awk -F': ' '/free percentage/{gsub("%","",$2);print $2}')
  if [ -n "$free" ] && [ "$free" -lt 20 ]; then log "STOP: system free memory ${free}% < 20%"; return 1; fi
  if [ -x "$HOME/AntColony/scripts/antctl.sh" ]; then
    "$HOME/AntColony/scripts/antctl.sh" health >/dev/null 2>&1
    if [ $? -eq 2 ]; then log "STOP: AntColony health is unhealthy"; return 1; fi
  fi
  return 0
}

ssd_guard || { log "STOP: SSD guard failed"; exit 3; }
[ -d "$ZIM" ] || { log "STOP: $ZIM missing"; exit 3; }
[ -f "$MANIFEST" ] || printf "file\turl\tbytes\tsha256\tverified\n" > "$MANIFEST"

fail=0
while read -r url; do
  [ -z "$url" ] && continue
  f="${url##*/}"; rel="${url#https://download.kiwix.org/}"
  ssd_guard || { log "STOP: SSD guard failed before $f"; exit 3; }
  health_ok || exit 4
  want=$(/usr/bin/curl -sfL -m60 "$url.sha256" | /usr/bin/grep -oE '^[0-9a-f]{64}')
  if [ -z "$want" ]; then log "ERROR: no official sha256 for $f"; fail=1; continue; fi
  if [ -f "$ZIM/$f" ]; then
    have=$(/usr/bin/shasum -a 256 "$ZIM/$f" | /usr/bin/cut -d' ' -f1)
    if [ "$have" = "$want" ]; then log "SKIP $f (already present, checksum ok)"; continue; fi
    log "WARN: $f exists with a different checksum; leaving it untouched and skipping"; fail=1; continue
  fi
  ok=0
  for m in $MIRRORS; do
    log "GET $f from $m"
    /usr/bin/curl -fL --retry 5 --retry-delay 10 -C - --limit-rate "$RATE" -sS -o "$ZIM/$f.part" "$m/$rel"
    rc=$?
    if [ $rc -ne 0 ]; then log "curl exit $rc for $f from $m"; continue; fi
    have=$(/usr/bin/shasum -a 256 "$ZIM/$f.part" | /usr/bin/cut -d' ' -f1)
    if [ "$have" = "$want" ]; then
      /bin/mv "$ZIM/$f.part" "$ZIM/$f"
      bytes=$(/usr/bin/stat -f %z "$ZIM/$f")
      printf "%s\t%s\t%s\t%s\t%s\n" "$f" "$url" "$bytes" "$want" "$(date '+%F %T')" >> "$MANIFEST"
      log "OK $f ($bytes bytes, sha256 verified)"; ok=1; break
    fi
    log "CHECKSUM MISMATCH for $f from $m; discarding partial file"
    /bin/rm -f "$ZIM/$f.part"
  done
  [ $ok -eq 1 ] || { log "ERROR: could not fetch a verified copy of $f"; fail=1; }
done < "$URLS"
log "DONE (failures: $fail)"
exit $fail
