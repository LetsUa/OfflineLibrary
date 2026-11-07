# Offline Library: Phase 3 Report (Health, Monitoring, Integrity, Version Control)

Date: 2026-11-05 · Hosts: M2 (server), M4 Pro (monitor, backups) · Status: **complete; approved by the user on 2026-11-05** with open acceptance items (§10). Phase 4 not started.

## 1. Result

**On the M2:**

- A read-only health check runs every 5 minutes and writes `health.json`.
- `health.json` is served at `http://oleksiis-mac-mini-m2.tail0ea77d.ts.net:8095/health.json`, along with daily metrics.

**On the M4 Pro:**

- **Monitor:** polls the M2's `health.json` and the local backup status every 5 minutes. It notifies only when the state **changes** (including recovery).
- **Integrity check:** a weekly job (Sunday 04:30) verifies every ZIM and the map against their recorded SHA-256 values over SSH. It never overlaps the nightly backup.

**Version control:** both Macs have a local git repository for scripts, config and docs, with no remote.

**Unchanged:** AntColony, LKB, net-failover, Ollama, SSH, the firewall, Tailscale and the 48 h monitor were **not modified**. Nothing was rebooted.

## 2. Decisions applied (user, 2026-11-05)

| # | Decision |
| --- | --- |
| P3-1 | `health.json` and daily metrics on the **M2's internal disk** (no new SSD permission for bash; SSD guard kept) |
| P3-2 (O-6) | **Separate** Offline Library monitor on the M4 (`com.offlinelibrary.monitor`); the AntColony monitor unchanged |
| P3-3 | Alerts: log + macOS notification on the M4, **on state changes only**; no Telegram |
| P3-4 | Thresholds as approved (§4) |
| P3-5 | M2 check every 5 min; M4 poll every 5 min; stale after 15 min |
| P3-6 | Weekly integrity check, Sunday 04:30, SHA-256 over SSH, no overlap with the backup, no automatic re-download |
| P3-7 | Local git repositories on both Macs, initial commits, no remotes |

## 3. Components

### M2 (`~/OfflineLibrary`)

| File | Purpose |
| --- | --- |
| `scripts/health.sh` | Health check (read-only). Writes `status/health.json` (atomic), `~/Library/Logs/OfflineLibrary/metrics/YYYY-MM-DD.csv` (kept 90 days) and `health.log` (transitions only). Exit 0/1/2 |
| `scripts/verify_integrity.sh` | SHA-256 check of every file in `manifests/zim-manifest.tsv` and `maps-manifest.tsv`. Runs **on the M2 in an SSH session** (launchd's bash can't read the SSD). Writes `status/integrity.json` and `integrity-<ts>.log`. Own lock. Never changes files |
| `launchd/com.offlinelibrary.health.plist` | `StartInterval 300`, `RunAtLoad`, `Background`, `Nice 10` |
| `config/Caddyfile` | New `handle /health.json` (root `~/OfflineLibrary/status`, `Cache-Control: no-store`, GET/HEAD only). Previous version kept as `config/Caddyfile.phase2.bak` |

### M4 (`~/OfflineLibrary`)

| File | Purpose |
| --- | --- |
| `scripts/monitor.py` | Monitor (Python 3.9 standard library only). State in `status/monitor-state.json`; log `~/Library/Logs/OfflineLibrary/monitor.log` (self-rotating at 5 MB) |
| `scripts/run_integrity.sh` | Weekly job: takes the job lock, runs `verify_integrity.sh` on the M2 over SSH, logs `integrity-run-<ts>.log`. Notifies only if the check **could not run** (a found problem reaches you through the monitor) |
| `scripts/joblock.sh` | Shared lock `status/jobs.lock` (with the owner PID). Waits up to 60 min; a lock whose process is gone is taken over and logged |
| `scripts/backup_docs.sh` | Phase 2 backup, now also takes the job lock first |
| `tests/test_monitor.py` | 7 unit tests with a fixture HTTP server |
| `launchd/com.offlinelibrary.monitor.plist` | `StartInterval 300`, `RunAtLoad` |
| `launchd/com.offlinelibrary.integrity.plist` | `StartCalendarInterval` Weekday 0, 04:30 |

## 4. Health checks and thresholds (M2)

| Check | Degraded | Unhealthy |
| --- | --- | --- |
| SSD guard (mount, UUID, marker; stat only) | — | fails |
| Kiwix `127.0.0.1:8090` | > 2 s | no HTTP 200 |
| Caddy `127.0.0.1:8095` | > 2 s | no HTTP 200 |
| Swap used | > 1 GB | > 2 GB |
| Memory free | < 25% | < 15% |
| SSD free | < 50 GB | < 20 GB |
| Internal disk free | < 20 GB | < 10 GB |
| Any log over 50 MB | yes | — |
| Integrity | last OK run over 8 days ago | last run failed or was refused |

**Notes:**

- **Transient spikes:** swap and memory only count when **two consecutive samples** (10 minutes) exceed a threshold. A single spike is shown as "first sample …, not counted yet".
- **Observed only:** AntColony health exit, LKB bot PID, LKB monitor loaded and net-failover state appear under `"observed"` in `health.json`. They never change the overall level and are never acted on.

**M4 monitor components** (overall = worst):

| Component | Rule |
| --- | --- |
| `m2_reachable` | Unhealthy only after **2 failed polls in a row** |
| `m2_health` | The M2's overall level, listing the failing checks |
| `m2_status_fresh` | Unhealthy if `health.json` is **older than 15 min**, measured against the **M2's own HTTP `Date` header**, so the M4's clock error (§9) doesn't matter |
| `docs_backup` | Degraded if the last OK backup is over 26 h old; unhealthy if over 50 h or the last result wasn't OK |

**Notifications:**

- The monitor builds a state "signature": overall level + failing components + the M2's failing checks.
- It notifies **only when the signature changes**: a new problem, a different problem, or recovery ("Offline Library recovered").
- An unchanged failure is logged on each poll but never notified again.
- Every transition is logged as `TRANSITION old -> new`.

## 5. Tests (no production service was stopped or changed)

| # | Test | Method | Result |
| --- | --- | --- | --- |
| 1 | Normal healthy state | Live M2 + live monitor | ✅ M2 `overall ok` (all 9 checks). Monitor `poll ok`; status 118–244 s old; **no notification** on first run |
| 2 | Stale M2 status | Fixture server: status 20 min older than its `Date` header | ✅ Unhealthy, one "stale" notification; 10 min old → ok |
| 3 | Failed HTTP check | (a) M2 health.sh with `OL_KIWIX_URL=127.0.0.1:9` in an isolated status folder; (b) fixture with `kiwix=unhealthy` | ✅ (a) `kiwix unhealthy: no valid answer (HTTP 000)`, exit 2; (b) one "UNHEALTHY" notification naming `kiwix` |
| 4 | Alert deduplication | Fixture: the same failure on 4 polls; then a different failure | ✅ 1 notification for 4 polls; a different failure → 1 new notification |
| 5 | Recovery notification | Fixture: degraded → ok → ok | ✅ One "Offline Library recovered"; no repeat |
| — | Transient spike | M2 isolated runs with simulated 10% free memory | ✅ A single sample is not counted; two in a row → unhealthy; back to normal → ok; transitions logged |
| — | Unreachable M2 | Fixture: closed port | ✅ First failed poll not counted; second → unhealthy (1 notification); further polls deduplicated; recovery notified |
| — | Backup status | Fixture: 30 h old → degraded; failed → unhealthy | ✅ |
| 6 | Git cleanliness | `git status --porcelain` after the initial commit | ✅ empty on both Macs (§7) |
| 7 | Integrity reporting | (a) M2 fixture with one good file, one **mismatch**, one **missing**, one **unlisted**; (b) a **real** run; (c) the M2's health check reading a failed fixture result | ✅ (a) exit 1; the log names `MISMATCH b.zim expected 0000… got f2c82dec…`, `MISSING c.zim`, `UNLISTED d.zim`; the mismatched file left **untouched**; "Nothing was changed or re-downloaded". (b) **11 files verified, all SHA-256 match** (10 ZIMs + map, 22.4 GB in 67 s; Kiwix and Caddy answered in ≤ 10 ms throughout). The next health run showed `integrity ok: 11 files verified`, also over the tailnet. (c) `integrity unhealthy: last run failed: …mismatch:b.zim` |
| 8 | Backup and integrity scheduling conflicts | (a) Integrity while a fixture "backup" holds a temp lock, 10 s wait; (b) stale lock (holder process gone); (c) the **real** backup while a test holder kept the real lock for 12 s; (d) the M2-side integrity lock held | ✅ (a) Waited, gave up, "did not run" notice (to file), exit 3. (b) "stale lock … taking it over", ran. (c) The backup waited 16 s, then completed: snapshot `20261105T224740Z`, verified. (d) Second run refused, exit 3. **Schedules:** backup daily 03:30 (takes 1–2 s); integrity Sunday 04:30 (about 70 s); 60 min apart, plus the lock |
| — | LaunchAgents | `launchctl print` after install | ✅ M2 `health`: run interval 300, runs 3, last exit 0. M4 `monitor`: runs ≥ 1, exit 0. M4 `integrity`: calendar Weekday 0 Hour 4 Minute 30, loaded. M4 `backup-docs`: unchanged |

**Monitor unit tests:**

- Command: `/usr/bin/python3 -m unittest discover -s ~/OfflineLibrary/tests -v` on the M4.
- Result: **7 tests, all OK**.

**Not verified visually:** a macOS notification shown *from the launchd agent* on the M4. All alert logic was tested with notifications written to a file. The first real state change will show whether the banner appears. If macOS blocks it, the transition is still in `monitor.log`.

## 6. Live status at the end of Phase 3

| Item | Value |
| --- | --- |
| M2 `health.json` | `overall ok`; SSD guard ok, Kiwix 1 ms, Caddy 1 ms, swap 0 MB, memory 60–61% free, SSD 884 GB, internal 95 GB, logs ok, integrity ok (11 files) |
| Observed | AntColony health 0, LKB bot PID 516, LKB monitor loaded, net-failover normal |
| M4 monitor | `ok`; docs backup ok (`20261105T224740Z`) |
| 48 h monitor | **untouched**: 23+ runs, all exit 0, every sample healthy |
| M2 swap / memory | 0 MB / 60% free |

## 7. Version control

| | M2 | M4 |
| --- | --- | --- |
| Repository | `~/OfflineLibrary/.git` | `~/OfflineLibrary/.git` |
| Remote | none | none |
| Identity | repo-local, user's name and e-mail | repo-local, user's name and e-mail |
| Tracked | `scripts/`, `config/Caddyfile`, `launchd/`, `docs/`, `web-src/` (copies of the authored portal and map viewer files deployed to the SSD), `manifests/` (copies of the URL and checksum lists), `README.md`, `.gitignore` | `scripts/`, `launchd/`, `tests/`, `docs/`, `README.md`, `.gitignore` |
| Ignored | `bin/`, `downloads/`, `caddy-home/`, `status/`, `config/*.bak`, logs, `.DS_Store` | `status/`, `__pycache__/`, `.DS_Store` |
| Never tracked | binaries, ZIMs, PMTiles, downloaded packages, Ollama models, personal documents, backups, secrets, SSH keys | same |

Before each commit, every staged file was listed and checked for size and for secret patterns (tokens, passwords, private keys, API keys). Both repositories are clean after the commit.

**Note:** `web-src/` and `manifests/` on the M2 are copies. The live files are on the SSD (`Library/web`, `Library/manifests`). After changing a live file, copy it back and commit.

## 8. Operations

| Task | Command |
| --- | --- |
| M2 health now | `cat ~/OfflineLibrary/status/health.json` on the M2, or open `…:8095/health.json` |
| M2 transitions | `cat ~/Library/Logs/OfflineLibrary/health.log` (M2) |
| Monitor state | `cat ~/OfflineLibrary/status/monitor-state.json`; `tail ~/Library/Logs/OfflineLibrary/monitor.log` (M4) |
| Run the integrity check now | M4: `~/OfflineLibrary/scripts/run_integrity.sh` (about 70 s of SSD reading on the M2) |
| Monitor tests | M4: `/usr/bin/python3 -m unittest discover -s ~/OfflineLibrary/tests -v` |
| Repository status | `git -C ~/OfflineLibrary status` (each Mac) |

**Rollback of Phase 3** (Phases 1–2 unaffected):

1. M4: `launchctl bootout gui/$(id -u)/com.offlinelibrary.monitor` and `…integrity`, then remove their plists.
2. M2: `launchctl bootout gui/$(id -u)/com.offlinelibrary.health`, then remove its plist.
3. Optional: restore `config/Caddyfile.phase2.bak` and restart Caddy, to stop serving `/health.json`.
4. The job lock in `backup_docs.sh` is harmless on its own; reverting it is a one-line change, tracked in git.

## 9. Findings and limits

- **The M4's clock is still about 1 h ahead of real UTC** (reported in Phase 2; not changed). The monitor's staleness check uses the M2's clock to avoid false alarms. The M4's log timestamps are local and look right; its UTC-named files read 1 h ahead.
- **Notifications** depend on macOS allowing banners from `osascript` in the agent context. Not confirmed visually (§5).
- **No alert leaves the M4** (no Telegram, by decision P3-3). If the M4 is off, nobody is notified, but the M2 keeps writing `health.json` and its metrics.
- **The integrity check reads the whole library weekly** (22.4 GB, about 70 s). Load rises briefly; services stayed fast in the test.
- **The 48 h monitor** finished on 2026-11-07 and was removed with the user's approval (see §10, item 4).

## 10. Open acceptance items (set by the user at approval, 2026-11-05)

| # | Item | Status |
| --- | --- | --- |
| 1 | M4 clock about 1 h fast: diagnose; propose any system time change before making it | ✅ **Fixed 2026-11-05** (§11.5): M4 rebooted (tz 2026f active) + automatic time turned on by the user; offset vs time.apple.com −0.0002 s |
| 2 | After a clock fix: confirm backup (03:30) and integrity (Sunday 04:30) run at the intended real local times, and that backup-age calculations stay correct | Partly ✅: **backup confirmed** — scheduled runs started at real 03:30:05 on 2026-11-06 and 03:30:04 on 2026-11-07 (`20261106T083005Z`, `20261107T083004Z`, both verified); the monitor's backup age is correct (10.5 h at 14:01 on 2026-11-07). **Integrity** first scheduled run 2026-11-08 04:30 still to be confirmed |
| 3 | Confirm that macOS shows the monitor's notification banner on the next **natural** state change (no failures created to test it) | **Pending**: 0 transitions in 542 polls up to 2026-11-07 14:01 |
| 4 | `com.offlinelibrary.watch48h` runs until 2026-11-07 12:00 CST; removal only with the user's separate approval | ✅ **Finished and removed 2026-11-07** with the user's approval. Last sample 17:50Z; the script stopped at `END_EPOCH` 18:00Z (13:00 local under the new UTC−5 rule). Results in `PHASE1_REPORT.md` §13. Agent booted out, plist deleted from `~/Library/LaunchAgents`; CSV, log, script and the repo plist kept |

## 11. M4 clock diagnosis (2026-11-05, read-only)

### 11.1 Facts

| | M2 | M4 Pro |
| --- | --- | --- |
| macOS | 26.6.2 | 27.0.1 |
| Time zone | `America/Winnipeg` | `America/Winnipeg` |
| **Active tz database** | **2026f** (switched at the M2's reboot, 2026-11-05 12:54) | **2026c** (2026f downloaded Oct 31 as `tz_latest`, **not active**) |
| Winnipeg offset used | UTC−5 ("EST") | UTC−6 ("CST") |
| System UTC clock vs time.apple.com | correct (+0.02 s) | **+3,595 s (about 1 h ahead)** |
| Local time shown | correct | correct, only because the UTC error cancels the old rule |

**Legal background (IANA tz release notes):**

- 2026e, 2026-09-29: "Manitoba moves to permanent −05 on 2026-10-31".
- 2026f, 2026-10-27, adds the related areas.

So since 2026-10-31, Winnipeg's legal time is UTC−5 all year. The M2 is fully correct. The M4 still applies the old rule (fall back to UTC−6 on 2026-11-01).

### 11.2 When and how the M4's clock moved

- At the reboot test (about 11:54 M4 time) the M4's UTC clock was still correct, and its local display was 1 h behind legal time.
- The M4's AntColony monitor log (one line every 2 min) has exactly one gap today: **13:30:46 → 14:32:41 (61.9 min)**. That is a one-hour forward step.
- The unified log shows `SignificantTimeChangeNotification` at **14:32:39** (new time), with screen capture (`replayd`) active.
- No `sudo`, `systemsetup` or `date` command was logged.
- The offset has stayed for more than 3 hours. With automatic time on, macOS would have corrected it.

**Most likely cause:** the clock was set by hand, about 1 h forward, in Date & Time settings during a Screen Sharing session. That made the M4's display match the new legal Manitoba time; it implies automatic network time is off. The automatic-time setting itself can't be read without admin rights.

Earlier claims checked: the M2 is not "set to Eastern" (corrected in `PHASE1_REPORT.md`), and its UTC clock was never wrong.

### 11.3 Effect on the Offline Library (before any fix)

| Item | Now | After the fix |
| --- | --- | --- |
| Backup schedule (03:30 M4 local) | M4 local = legal local, so it runs at **real 03:30** | M4 local = legal local (UTC−5) → real 03:30 ✅ |
| Integrity schedule (Sunday 04:30) | real 04:30 | real 04:30 ✅ |
| M2-status staleness check | uses the M2's HTTP `Date` header; unaffected | unaffected ✅ |
| Backup age | status written and read with the same (wrong) M4 clock, so the age is correct | statuses written **before** the fix read about 1 h too young; still "ok" (no negative-age alarm: below all thresholds). Correct from the next backup on |
| Snapshot names (UTC) | 1 h ahead | correct; a manual backup on the day of the fix could get an earlier name than the last pre-fix one. Cosmetic only (`LATEST` tracks the real latest) |

### 11.4 Proposed correction (needs admin rights; **not applied**)

1. **Activate tz database 2026f on the M4** (already downloaded). On the M2 this happened at a reboot. A **reboot of the M4** is the expected way; it needs the user's approval.
2. **Turn "Set time and date automatically" back on** (System Settings → General → Date & Time; admin password). macOS then sets the UTC clock back by about 1 h.
3. Keep the time zone `America/Winnipeg` (no manual offset zone).

Do steps 1 and 2 together. Doing only one leaves the local display 1 h wrong:
- step 2 alone → shows UTC−6 time;
- step 1 alone → 1 h ahead.

**Checks afterwards** (by Claude, read-only):

- `sntp` offset ≈ 0;
- `zdump America/Winnipeg` shows −05;
- `/var/db/timezone/zoneinfo` → 2026f;
- the next backup and integrity runs start at real 03:30 / Sunday 04:30;
- the monitor's backup age is correct after the next backup.

**Side effects:** the UTC clock steps back about 1 h once. M4 log lines may repeat an hour of timestamps; nothing is deleted or restarted. The LKB worker, Ollama and the AntColony monitor keep running.

### 11.5 Result after the fix (2026-11-05, 20:44 local)

**What was done:**

- The user rebooted the M4 at about 18:26. tz 2026f became active; `zdump America/Winnipeg` shows EST (−05).
- The UTC clock was still +3,595 s. The user then turned on "Set time and date automatically".

| Check | Result |
| --- | --- |
| M4 vs time.apple.com | **−0.0002 s** |
| M2 vs time.apple.com | +0.07 s |
| Local time M4 / M2 / apple.com Date | 20:44 EST on both = 01:44 UTC (apple.com 01:44:16 GMT) ✅ |
| M4 LaunchAgents after the reboot | monitor running (40 runs, all exit 0); backup-docs and integrity loaded, waiting for their times |
| Monitor during the reboot | one failed poll (M2 name not resolvable while the network came up). The 2-poll rule kept it from alerting; **0 transitions**, no false alarm |
| Schedules | M4 local time is now legal Manitoba time, so backup 03:30 and integrity Sunday 04:30 fire at the right real times |
| Backup age | As predicted in §11.3: the last status (written before the fix with the +1 h clock) reads **about 1 h younger** (2.9 h shown, 3.9 h real). Still "ok"; exact again after tonight's backup |

**Still to confirm:**

- the first nightly backup at real 03:30 on 2026-11-06, and its age afterwards;
- the first scheduled integrity run on Sunday 2026-11-08 at 04:30;
- the notification banner (needs a natural transition).
