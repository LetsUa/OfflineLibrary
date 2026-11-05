#!/bin/bash
# Offline Library: M2 health check (Phase 3). Run every 5 minutes by com.offlinelibrary.health.
#
# Read-only checks. Never restarts or changes anything. Writes ONLY to the internal disk:
#   ~/OfflineLibrary/status/health.json            (served by Caddy at /health.json)
#   ~/Library/Logs/OfflineLibrary/metrics/YYYY-MM-DD.csv   (kept 90 days)
#   ~/Library/Logs/OfflineLibrary/health.log       (state transitions only)
# Exit code: 0 ok, 1 degraded, 2 unhealthy.
#
# Thresholds (approved P3-4, 2026-11-05). Memory/swap checks need two consecutive samples
# over a threshold before they count, so one transient spike never raises the level.
# AntColony, LKB and net-failover are observed only and never affect the overall level.
set -u
umask 022
DIR="$(cd "$(dirname "$0")" && pwd)"
. "$DIR/ssd_guard.sh"
STATUS_DIR="${OL_STATUS_DIR:-$HOME/OfflineLibrary/status}"
METRICS_DIR="${OL_METRICS_DIR:-$HOME/Library/Logs/OfflineLibrary/metrics}"
LOG_DIR="$HOME/Library/Logs/OfflineLibrary"
HLOG="${OL_HEALTH_LOG:-$LOG_DIR/health.log}"
KIWIX_URL="${OL_KIWIX_URL:-http://127.0.0.1:8090/}"
CADDY_URL="${OL_CADDY_URL:-http://127.0.0.1:8095/}"
PREV="$STATUS_DIR/health-prev.env"
mkdir -p "$STATUS_DIR" "$METRICS_DIR"

NOW_UTC=$(date -u '+%FT%TZ')
NOW_EPOCH=$(date +%s)
CHECKS=""          # JSON fragments
OVERALL=0          # 0 ok, 1 degraded, 2 unhealthy
SUMMARY=""         # "name=level " for transition logging
lvl_name() { case $1 in 0) echo ok;; 1) echo degraded;; *) echo unhealthy;; esac; }
add_check() { # name level detail
  local name=$1 level=$2 detail=$3
  [ "$level" -gt "$OVERALL" ] && OVERALL=$level
  detail=$(printf '%s' "$detail" | sed 's/\\/\\\\/g; s/"/\\"/g')
  CHECKS="$CHECKS${CHECKS:+,}\"$name\":{\"level\":\"$(lvl_name "$level")\",\"detail\":\"$detail\"}"
  SUMMARY="$SUMMARY$name=$(lvl_name "$level") "
}
# previous raw levels for the "two consecutive samples" rule
PREV_SWAP_RAW=0; PREV_MEM_RAW=0
[ -f "$PREV" ] && . "$PREV"
PREV_SUMMARY="${PREV_SUMMARY:-}"

# 1. SSD guard (mount, UUID, marker; stat only, no reads)
if ssd_guard 2>/dev/null; then add_check ssd_guard 0 "mounted, UUID and marker ok"; ssd=1
else add_check ssd_guard 2 "$(ssd_guard 2>&1 | sed 's/^[0-9-]* [0-9:]* //')"; ssd=0; fi

# 2-3. HTTP services
http_check() { # name url
  local out code t ms
  out=$(/usr/bin/curl -s -m 10 -o /dev/null -w '%{http_code} %{time_total}' "$2" 2>/dev/null)
  code=${out%% *}; t=${out#* }
  ms=$(/usr/bin/awk -v t="$t" 'BEGIN{printf "%d", t*1000}')
  if [ "$code" != "200" ]; then add_check "$1" 2 "no valid answer (HTTP ${code:-none})"
  elif [ "$ms" -gt 2000 ]; then add_check "$1" 1 "slow: ${ms} ms"
  else add_check "$1" 0 "HTTP 200 in ${ms} ms"; fi
  eval "${1}_ms=$ms; ${1}_code=$code"
}
http_check kiwix "$KIWIX_URL"
http_check caddy "$CADDY_URL"

# 4-5. Memory (two consecutive samples rule)
swap_mb=$(/usr/sbin/sysctl -n vm.swapusage | /usr/bin/awk '{for(i=1;i<=NF;i++) if($i=="used"){v=$(i+2); sub("M","",v); print int(v)}}')
swap_mb=${OL_TEST_SWAP_MB:-$swap_mb}
mem_free=$(/usr/bin/memory_pressure 2>/dev/null | /usr/bin/awk -F': ' '/free percentage/{gsub("%","",$2);print $2}')
mem_free=${OL_TEST_MEM_FREE:-$mem_free}
swap_raw=0; [ "$swap_mb" -gt 1024 ] && swap_raw=1; [ "$swap_mb" -gt 2048 ] && swap_raw=2
mem_raw=0; [ "$mem_free" -lt 25 ] && mem_raw=1; [ "$mem_free" -lt 15 ] && mem_raw=2
swap_eff=$swap_raw; [ "$PREV_SWAP_RAW" -lt "$swap_eff" ] && swap_eff=$PREV_SWAP_RAW
mem_eff=$mem_raw;   [ "$PREV_MEM_RAW" -lt "$mem_eff" ] && mem_eff=$PREV_MEM_RAW
note=""; [ "$swap_raw" -gt "$swap_eff" ] && note=" (first sample over threshold, not counted yet)"
add_check swap "$swap_eff" "${swap_mb} MB used$note"
note=""; [ "$mem_raw" -gt "$mem_eff" ] && note=" (first sample under threshold, not counted yet)"
add_check memory "$mem_eff" "${mem_free}% free$note"

# 6-7. Disk space
ssd_free=""; if [ "$ssd" = 1 ]; then ssd_free=$(/bin/df -g "$OL_VOLUME" | /usr/bin/awk 'NR==2{print $4}'); fi
int_free=$(/bin/df -g / | /usr/bin/awk 'NR==2{print $4}')
if [ -z "$ssd_free" ]; then add_check ssd_space 2 "unknown (SSD not available)"
elif [ "$ssd_free" -lt 20 ]; then add_check ssd_space 2 "${ssd_free} GB free"
elif [ "$ssd_free" -lt 50 ]; then add_check ssd_space 1 "${ssd_free} GB free"
else add_check ssd_space 0 "${ssd_free} GB free"; fi
if [ "$int_free" -lt 10 ]; then add_check internal_space 2 "${int_free} GB free"
elif [ "$int_free" -lt 20 ]; then add_check internal_space 1 "${int_free} GB free"
else add_check internal_space 0 "${int_free} GB free"; fi

# 8. Log sizes (warn over 50 MB)
big=$(/usr/bin/find "$LOG_DIR" -type f -size +50M 2>/dev/null | /usr/bin/sed "s#$LOG_DIR/##" | /usr/bin/tr '\n' ' ')
if [ -n "$big" ]; then add_check logs 1 "over 50 MB: $big"; else add_check logs 0 "all logs under 50 MB"; fi

# 9. Integrity (written by verify_integrity.sh; weekly)
INTEG="$STATUS_DIR/integrity.json"
if [ ! -f "$INTEG" ]; then add_check integrity 0 "no run yet"
else
  ires=$(/usr/bin/sed -n 's/.*"result":"\([a-z]*\)".*/\1/p' "$INTEG")
  iep=$(/usr/bin/sed -n 's/.*"epoch":\([0-9]*\).*/\1/p' "$INTEG")
  imsg=$(/usr/bin/sed -n 's/.*"message":"\([^"]*\)".*/\1/p' "$INTEG")
  iage=$(( (NOW_EPOCH - ${iep:-0}) / 3600 ))
  if [ "$ires" != "ok" ]; then add_check integrity 2 "last run ${ires:-unknown}: $imsg"
  elif [ "$iage" -gt 192 ]; then add_check integrity 1 "last ok run ${iage} h ago (over 8 days)"
  else add_check integrity 0 "ok ${iage} h ago: $imsg"; fi
fi

# Observed only (never affect the overall level, never acted on)
"$HOME/AntColony/scripts/antctl.sh" health >/dev/null 2>&1; ant=$?
lkb_pid=$(/bin/launchctl list | /usr/bin/awk '$3=="com.lkb.bot"{print $1}')
lkb_mon=$(/bin/launchctl list | /usr/bin/grep -c 'com.lkb.monitor$')
nf=$("$HOME/net-failover/net-failover.sh" status 2>/dev/null | /usr/bin/awk -F': ' '/^state:/{print $2}')
OBS="\"antcolony_health_exit\":$ant,\"lkb_bot_pid\":\"${lkb_pid:-}\",\"lkb_monitor_loaded\":$lkb_mon,\"netfailover_state\":\"${nf:-unknown}\""

# Write health.json atomically
OVERALL_NAME=$(lvl_name $OVERALL)
printf '{"host":"m2","time":"%s","epoch":%s,"overall":"%s","checks":{%s},"observed":{%s},"version":1}\n' \
  "$NOW_UTC" "$NOW_EPOCH" "$OVERALL_NAME" "$CHECKS" "$OBS" > "$STATUS_DIR/health.json.tmp" \
  && /bin/mv "$STATUS_DIR/health.json.tmp" "$STATUS_DIR/health.json"

# Metrics (one row per run, daily file, 90 days)
MF="$METRICS_DIR/$(date -u '+%F').csv"
[ -f "$MF" ] || echo "ts_utc,overall,ssd_guard,kiwix_code,kiwix_ms,caddy_code,caddy_ms,swap_mb,mem_free_pct,ssd_free_gb,internal_free_gb,antcolony_exit,lkb_bot_pid,netfailover" > "$MF"
echo "$NOW_UTC,$OVERALL_NAME,$ssd,${kiwix_code:-},${kiwix_ms:-},${caddy_code:-},${caddy_ms:-},$swap_mb,$mem_free,${ssd_free:-},$int_free,$ant,${lkb_pid:-},${nf:-}" >> "$MF"
/usr/bin/find "$METRICS_DIR" -name '20*.csv' -type f -mtime +90 -delete 2>/dev/null

# Log transitions only
if [ "$SUMMARY" != "$PREV_SUMMARY" ]; then
  echo "$(date '+%F %T %Z') overall=$OVERALL_NAME | $SUMMARY" >> "$HLOG"
fi
printf 'PREV_SWAP_RAW=%s\nPREV_MEM_RAW=%s\nPREV_SUMMARY="%s"\n' "$swap_raw" "$mem_raw" "$SUMMARY" > "$PREV.tmp" && /bin/mv "$PREV.tmp" "$PREV"
exit $OVERALL
