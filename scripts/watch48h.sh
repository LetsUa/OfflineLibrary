#!/bin/bash
# Offline Library: Phase 1 48-hour observation sampler (temporary).
# Run every 10 minutes by com.offlinelibrary.watch48h. Read-only checks; appends one CSV row
# to ~/Library/Logs/OfflineLibrary (launchd's bash has no Removable Volumes permission). Does nothing after END_EPOCH (2026-11-07 12:00 CST = 18:00 UTC).
END_EPOCH=1794074400
[ "$(date +%s)" -ge "$END_EPOCH" ] && exit 0
DIR="$(cd "$(dirname "$0")" && pwd)"
. "$DIR/ssd_guard.sh"
LOG="$HOME/Library/Logs/OfflineLibrary/watch48h.log"
guard=1; ssd_guard 2>>"$LOG" || guard=0
CSV="$HOME/Library/Logs/OfflineLibrary/phase1-48h.csv"
[ -f "$CSV" ] || echo "ts_utc,ssd_guard,swap_used_mb,mem_free_pct,load1,kiwix_pid,kiwix_rss_mb,kiwix_http,kiwix_ms,antcolony_health,lkb_bot_pid,lkb_monitor_loaded,netfailover_state,ssd_free_gb,internal_free_gb" > "$CSV"
ts=$(date -u '+%FT%TZ')
swap=$(/usr/sbin/sysctl -n vm.swapusage | /usr/bin/awk '{for(i=1;i<=NF;i++) if($i=="used"){v=$(i+2); sub("M","",v); print int(v)}}')
free=$(/usr/bin/memory_pressure 2>/dev/null | /usr/bin/awk -F': ' '/free percentage/{gsub("%","",$2);print $2}')
load=$(/usr/sbin/sysctl -n vm.loadavg | /usr/bin/awk '{print $2}')
kpid=$(/usr/bin/pgrep -f 'OfflineLibrary/bin/kiwix/kiwix-serve' | head -1)
krss=""; [ -n "$kpid" ] && krss=$(( $(/bin/ps -o rss= -p "$kpid") / 1024 ))
read -r kcode ktime <<< "$(/usr/bin/curl -s -m10 -o /dev/null -w '%{http_code} %{time_total}' http://127.0.0.1:8090/)"
kms=$(/usr/bin/awk -v t="$ktime" 'BEGIN{printf "%d", t*1000}')
"$HOME/AntColony/scripts/antctl.sh" health >/dev/null 2>&1; ant=$?
lkb=$(/bin/launchctl list | /usr/bin/awk '$3=="com.lkb.bot"{print $1}')
lkbmon=$(/bin/launchctl list | /usr/bin/grep -c 'com.lkb.monitor$')
nf=$("$HOME/net-failover/net-failover.sh" status 2>/dev/null | /usr/bin/awk -F': ' '/^state:/{print $2}')
ssd=$(/bin/df -g "$OL_VOLUME" | /usr/bin/awk 'NR==2{print $4}')
int=$(/bin/df -g / | /usr/bin/awk 'NR==2{print $4}')
echo "$ts,$guard,$swap,$free,$load,$kpid,$krss,$kcode,$kms,$ant,$lkb,$lkbmon,$nf,$ssd,$int" >> "$CSV"
