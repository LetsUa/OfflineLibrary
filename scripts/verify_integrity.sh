#!/bin/bash
# Offline Library: SHA-256 integrity check of the library files listed in the manifests (Phase 3).
# Runs ON THE M2, started over SSH by the M4's weekly job (Sunday 04:30). SSH sessions can read
# the SSD; launchd's bash on the M2 cannot, which is why this is not a local LaunchAgent.
#
# Never re-downloads, replaces or deletes anything. Records every file's result.
#   status: ~/OfflineLibrary/status/integrity.json  (read by health.sh)
#   log:    ~/Library/Logs/OfflineLibrary/integrity-<UTC ts>.log
# Exit: 0 all ok, 1 mismatch/missing/unlisted file, 3 refused (SSD guard, lock, bad manifest).
#
# Test mode (isolated fixtures only): OL_INTEG_SPECS="<manifest.tsv>:<folder> ...", OL_STATUS_DIR,
# OL_INTEG_LOG, OL_INTEG_SKIP_GUARD=1 (fixtures are not on the SSD).
set -u
DIR="$(cd "$(dirname "$0")" && pwd)"
. "$DIR/ssd_guard.sh"
STATUS_DIR="${OL_STATUS_DIR:-$HOME/OfflineLibrary/status}"
LOG_DIR="$HOME/Library/Logs/OfflineLibrary"
TS=$(date -u '+%Y%m%dT%H%M%SZ')
LOG="${OL_INTEG_LOG:-$LOG_DIR/integrity-$TS.log}"
LOCK="$STATUS_DIR/integrity.lock"
mkdir -p "$STATUS_DIR" "$LOG_DIR"
exec > >(tee -a "$LOG") 2>&1
log() { echo "$(date '+%F %T %Z') $*"; }
write_status() { # result message
  printf '{"time":"%s","epoch":%s,"result":"%s","message":"%s","log":"%s"}\n' \
    "$(date -u '+%FT%TZ')" "$(date +%s)" "$1" "$2" "$LOG" > "$STATUS_DIR/integrity.json.tmp" \
    && mv "$STATUS_DIR/integrity.json.tmp" "$STATUS_DIR/integrity.json"
}
refuse() { log "REFUSED: $*"; write_status refused "$*"; exit 3; }

if ! mkdir "$LOCK" 2>/dev/null; then log "REFUSED: another integrity run holds $LOCK"; exit 3; fi
trap 'rmdir "$LOCK" 2>/dev/null' EXIT

if [ "${OL_INTEG_SKIP_GUARD:-0}" != 1 ]; then ssd_guard || refuse "SSD guard failed"; fi
ROOT="${OL_INTEG_BASE:-$OL_ROOT}"
# Each manifest: TSV with header; column 1 = file name; the sha256 column is found by header name.
# Default manifests and the folder their files live in:
SPECS="${OL_INTEG_SPECS:-$ROOT/manifests/zim-manifest.tsv:$ROOT/zim $ROOT/manifests/maps-manifest.tsv:$ROOT/maps}"

log "integrity check start $TS"
total=0; bad=0; DETAIL=""
for spec in $SPECS; do
  man=${spec%%:*}; dir=${spec#*:}
  [ -f "$man" ] || refuse "manifest missing: $man"
  col=$(head -1 "$man" | tr '\t' '\n' | grep -nx sha256 | cut -d: -f1)
  [ -n "$col" ] || refuse "no sha256 column in $man"
  log "manifest $(basename "$man") -> $dir"
  while IFS=$'\t' read -r -a f; do
    name=${f[0]}; want=${f[$((col-1))]}
    total=$((total+1))
    if [ ! -f "$dir/$name" ]; then
      log "MISSING $name"; bad=$((bad+1)); DETAIL="$DETAIL missing:$name"; continue
    fi
    have=$(shasum -a 256 "$dir/$name" | cut -d' ' -f1)
    if [ "$have" = "$want" ]; then log "OK $name"
    else log "MISMATCH $name expected $want got $have"; bad=$((bad+1)); DETAIL="$DETAIL mismatch:$name"; fi
  done < <(tail -n +2 "$man")
  # files present but not in the manifest (ignoring library.xml and in-progress downloads)
  for p in "$dir"/*; do
    [ -f "$p" ] || continue
    b=$(basename "$p")
    case "$b" in library.xml|*.part) continue;; esac
    if ! tail -n +2 "$man" | cut -f1 | grep -qxF "$b"; then
      log "UNLISTED $b (present in $dir, not in $(basename "$man"))"; bad=$((bad+1)); DETAIL="$DETAIL unlisted:$b"
    fi
  done
done
if [ "$bad" -eq 0 ]; then
  log "DONE: $total files verified, all SHA-256 match"; write_status ok "$total files verified"; exit 0
else
  log "DONE: $bad problem(s) in $total listed files:$DETAIL. Nothing was changed or re-downloaded."
  write_status failed "$bad problem(s):$DETAIL"; exit 1
fi
