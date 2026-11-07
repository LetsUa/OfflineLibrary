# Offline Library: Phase 1 Installation Report

Date: 2026-11-05 · Host: M2 Mac mini (`oleksiis-mac-mini-m2`) · Status: **complete and approved by the user (2026-11-05); reboot test passed. Phase 2 not started.**

## 1. Result

Kiwix 3.8.2 (native arm64) serves the 10-file Tier 1 library from the external SSD. It listens only on `127.0.0.1:8090` and is shared to the tailnet with Tailscale Serve over plain HTTP. It refuses LAN connections. Funnel is off. Existing services are unaffected.

**Access URL (tailnet devices only):** `http://oleksiis-mac-mini-m2.tail0ea77d.ts.net:8090/`

- The short name `http://oleksiis-mac-mini-m2:8090/` also works where MagicDNS is on.
- The bare Tailscale IP (`100.120.154.36:8090`) returns 404, because Tailscale Serve routes by host name.

## 2. What was installed

| Item | Location |
| --- | --- |
| kiwix-tools 3.8.2 (`kiwix-serve`, `kiwix-manage`, `kiwix-search`) | `~/OfflineLibrary/bin/kiwix-tools-3.8.2/` (symlink `bin/kiwix`) |
| Release archive + its SHA-256 | `~/OfflineLibrary/downloads/` |
| Scripts | `~/OfflineLibrary/scripts/`: `ssd_guard.sh`, `run_kiwix.sh`, `download_zims.sh`, `verify_kiwix.py`, `verify_zimgit.py` |
| LaunchAgent | `~/Library/LaunchAgents/com.offlinelibrary.kiwix.plist` (copy in `~/OfflineLibrary/launchd/`) |
| Logs | `~/Library/Logs/OfflineLibrary/kiwix.log`, `download.log` (internal disk, by design) |
| Library data | `/Volumes/WorkSpace1T/Library/` (marker `.library-data-root`; `zim/`, `manifests/`; empty `docs/ maps/ web/ metrics/ backups/` for later phases) |
| Tailscale Serve entry | `http:8090 → http://127.0.0.1:8090`, tailnet only |

Nothing else was installed: no Homebrew packages, Docker, Open WebUI, Qdrant or other services.

## 3. Release verification (condition 1)

| Check | Result |
| --- | --- |
| Official build | `kiwix-tools_macos-arm64-3.8.2.tar.gz` from Kiwix's release directory |
| Official checksum | Kiwix publishes **only an MD5** for this release (no `.sha256`; the GitHub release has no assets). MD5 from download.kiwix.org `60d934c0cc75e5d2db83d2ed2de000ce`: **match** |
| Independent copies | Downloaded from mirrors.dotsrc.org and ftp.nluug.nl. **Identical** SHA-256 `5c64d43176627e558a117146b02ea36b7da2b0cd3a332cbff075cde05d9585f9` |
| Architecture | `Mach-O 64-bit executable arm64` (native) |
| Linked libraries | macOS system frameworks and libc++ only |
| Signature | **Ad-hoc**, not notarized. Gatekeeper (`spctl`) rejects it. It runs because curl downloads are not quarantined. Normal for Kiwix's command-line builds; recorded as a risk (§9) |
| Version | `kiwix-tools 3.8.2`, libkiwix 14.2.0, libzim 9.5.0, libxapian 1.4.23 |

## 4. Content (conditions 9 and 10)

**Before downloading:**

- the SSD had 905 GB free;
- the plan needed 21.4 GB;
- every file had an official SHA-256 (`.sha256`), which matched the hash in its `.meta4` metalink.

**Download details:**

- Kiwix's default mirror delivered about 35 KB/s to both Macs, so downloads used Kiwix's listed mirror `mirrors.dotsrc.org` (about 10–20 MB/s), capped at 20 MB/s.
- Each file was written to `<name>.part` on the SSD, verified, then renamed.
- 11:00–11:19, **0 failures**.

**Second pass** (re-fetched the official checksums, re-hashed every file): 10 × "already present, checksum ok", nothing re-downloaded, no `.part` files left.

| File | Bytes | Kiwix check |
| --- | --- | --- |
| wikipedia_en_all_mini_2026-06.zim | 12,531,679,311 | opens; search "water" 195,613 hits |
| wikipedia_en_medicine_maxi_2026-10.zim | 1,864,210,320 | opens; 11,137 hits |
| ifixit_en_all_2025-12.zim | 3,570,695,757 | opens; 6,619 hits |
| www.ready.gov_en_2024-12.zim | 2,429,921,822 | opens; 490 hits |
| wwwnc.cdc.gov_en_all_2024-11.zim | 178,326,622 | opens; 1,860 hits |
| zimgit-post-disaster_en_2024-05.zim | 644,665,513 | opens; 108 PDFs; first and last open as valid PDFs |
| zimgit-food-preparation_en_2025-04.zim | 97,822,565 | opens; 17 PDFs; first and last open |
| zimgit-medicine_en_2024-08.zim | 70,179,585 | opens; 12 PDFs; first and last open |
| zimgit-knots_en_2024-08.zim | 27,945,133 | opens; 11 PDFs; first and last open |
| zimgit-water_en_2024-08.zim | 20,924,451 | opens; 7 PDFs; first and last open |
| **Total** | **21,436,371,079** | 10/10 |

The full SHA-256 list and source URLs are in `/Volumes/WorkSpace1T/Library/manifests/zim-manifest.tsv`; the URL list is in `manifests/tier1.urls`.

**Changes from the agreed list:**

- **Wikipedia Medicine is the 2026-10 edition.** The 2026-01 edition named in the design is no longer on Kiwix's server. Same collection, newer build.
- **iFixit is 3.57 GB.** The design said 3.4 GB.
- **CDC is 0.18 GB.** The design said 0.17 GB.

## 5. Storage safety (conditions 2 and 3)

**SSD guard** (`ssd_guard.sh`). Kiwix and the downloader run only if all three checks pass:

1. `/Volumes/WorkSpace1T` is mounted as APFS;
2. its Volume UUID is `976D912F-85D8-4D2A-B8DC-B936DB912954`;
3. `Library/.library-data-root` exists.

It never creates anything.

| Test | Result |
| --- | --- |
| Real SSD | pass |
| Missing marker | refused (exit 1) |
| Volume not mounted | refused (exit 1) |
| Wrong UUID | refused (exit 1) |

**Where things live:**

- **Library data:** library.xml, ZIMs, manifests and partial downloads are only on the SSD.
- **Internal disk:** the binaries, scripts, plist and logs (44 KB of logs). Logs stay internal so an SSD failure is still recorded.
- **Not tested:** unplugging the SSD with the service running. AntColony and LKB use the same disk. With the volume gone, the library path doesn't exist, so kiwix-serve cannot create files there; the wrapper refuses to restart until the guard passes.

## 6. Service (conditions 4 and 5)

**LaunchAgent `com.offlinelibrary.kiwix`:**

- runs `/bin/bash run_kiwix.sh`;
- `RunAtLoad`, `KeepAlive`, `ThrottleInterval 60` (so it retries once a minute while the guard fails);
- `ExitTimeOut 30` (SIGTERM, then SIGKILL after 30 s);
- `Nice 5`.

**kiwix-serve options:**

- `--address=127.0.0.1 --port=8090`
- `--library …/zim/library.xml --monitorLibrary`
- `--threads=2`
- `--blockexternal` (no links out to the internet)
- `--nodatealiases`
- `--skipInvalid`

`run_kiwix.sh` `exec`s kiwix-serve, so launchd's stop signal reaches it directly.

| Test | Result |
| --- | --- |
| Listening sockets | only `127.0.0.1:8090` |
| `launchctl kickstart -k` (clean restart) | old PID stopped, new PID serving within 1 s; all 10 books re-verified |
| macOS privacy permission | First start blocked opening `library.xml` until "Removable Volumes" access was granted to `kiwix-serve`. The user granted it at the M2 on 2026-11-05 |
| Reboot | **Passed** (approved; §12) |

## 7. Network (conditions 6 and 7)

| Test (from the M4 Pro) | Result |
| --- | --- |
| Tailnet host name, port 8090 | **200**, 0.12 s |
| Wikipedia search over the tailnet ("winnipeg") | 12,109 results |
| Article over the tailnet (`/content/wikipedia_en_all_mini_2026-06/Winnipeg`) | 200, 30 KB |
| M2 Ethernet `10.0.0.26:8090` | **connection refused** |
| M2 Wi-Fi `10.0.0.127:8090` | **connection refused** |
| Control: `10.0.0.26:22` (SSH) | reachable, so the LAN path itself works |
| `tailscale serve status` | "(tailnet only)" |
| Funnel | `AllowFunnel: None`; never enabled |

**Not tested yet:** access from a phone or another tailnet device. The M4 is the "other device" tested here.

## 8. Resources and health (requirements 8 and 9)

| Measure | Before Phase 1 (11:00) | After Phase 1 (11:49) |
| --- | --- | --- |
| M2 swap used | 573 MB of 2 GB | 525 MB of 2 GB |
| System memory free | 73% | 73% |
| Load average | ~2.0–2.2 | ~2.2–2.4 |
| kiwix-serve memory | — | **239 MB footprint idle**; 317 MB right after the search tests; 0% CPU idle |
| Internal disk free | 82 GB | 82 GB (`~/OfflineLibrary` 36 MB) |
| SSD free | 905 GB | 885 GB (`Library/` 20 GiB) |
| AntColony | health OK | health OK (`/api/health` "ok", newest frame 0.0 s old) |
| LKB bot | loaded, PID 24161 | loaded, same PID (up 18 days) |
| LKB monitor | loaded | loaded; last activity 11:47 |
| net-failover | normal, Ethernet + Wi-Fi OK | normal, Ethernet + Wi-Fi OK |

**Notes:**

- kiwix-serve uses more memory than the design's estimate of 0.05–0.2 GB. Full-text search keeps index data in memory, and part of it is the reclaimable file cache. It is still well below NOMAD's roughly 3 GB, and swap did not grow.
- The LKB bot log's last entries are Telegram "Bad Gateway" errors. That log was last written on **2026-11-03 08:04**, before this work, so they are unrelated. The bot process is the same as at the baseline.

**Not changed:** AntColony, LKB, net-failover, Ollama, SSH and the firewall.

## 9. Known limitations and risks

- **No authentication.** Any device in the tailnet that the ACL allows can read the library (`yoris-macbook-pro`, an iPhone, the iMac; decision O-4 is still open).
- **The PDF collections (zimgit) are not full-text searchable.** Kiwix's search returns no results inside them. Use each collection's own page, which lists and filters documents by title.
- **Ad-hoc signed binary.** The Removable Volumes permission is tied to this exact build, so a Kiwix update needs the permission granted again at the M2. Gatekeeper would block the binary if it were ever quarantined (for example, if it arrived through a browser download).
- **Kiwix's default download server is slow** (about 35 KB/s on 2026-11-05). Future downloads should use a listed mirror and always verify against download.kiwix.org's official `.sha256`.
- **No health monitoring yet.** Health checks, metrics and the M4 monitor come in Phase 3. Until then, check with the commands below.

## 10. Operations

| Task | Command (on the M2) |
| --- | --- |
| Status | `launchctl print gui/$(id -u)/com.offlinelibrary.kiwix \| grep -E "state\|pid"` |
| Verify all books | `/usr/bin/python3 ~/OfflineLibrary/scripts/verify_kiwix.py` |
| Restart | `launchctl kickstart -k gui/$(id -u)/com.offlinelibrary.kiwix` |
| Stop (until next login) | `launchctl bootout gui/$(id -u)/com.offlinelibrary.kiwix` |
| Start | `launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.offlinelibrary.kiwix.plist` |
| Re-verify checksums | `~/OfflineLibrary/scripts/download_zims.sh /Volumes/WorkSpace1T/Library/manifests/tier1.urls` (skips files that verify) |
| Tailnet share | `/Applications/Tailscale.app/Contents/MacOS/Tailscale serve status` |
| Remove the share | `… Tailscale serve --http=8090 off` |
| Log | `~/Library/Logs/OfflineLibrary/kiwix.log` |

**Rollback of Phase 1:**

1. Remove the share: `serve --http=8090 off`.
2. Stop the service: `bootout`.
3. Remove the plist from `~/Library/LaunchAgents`.

The library data on the SSD and `~/OfflineLibrary` stay. Delete them only on request.

## 11. Acceptance (from the design, §10 Phase 1)

| Criterion | Status |
| --- | --- |
| Opens over Tailscale on another device | ✅ from the M4 Pro; phone not yet tested |
| Full-text search works | ✅ (except inside the PDF collections, see §9) |
| Nothing listens on the LAN | ✅ |
| Survives a reboot | ✅ 2026-11-05 (§12) |
| After 48 h, swap no worse than baseline +0.3 GB; AntColony and LKB healthy | ⏳ monitoring active until **2026-11-07 12:00 CST** (§13). Threshold: swap ≤ 0.87 GB (pre-reboot baseline 0.57 GB + 0.3). At +1 h: swap −48 MB; after the reboot: 0 MB; all healthy |

## 12. Reboot test (approved by the user, 2026-11-05)

**Pre-checks:**

- FileVault is off, so there's no unlock screen;
- auto-login is set for `oleksiimitriaiev`;
- `autorestart 1`.

**Method:** a normal restart via `osascript` → System Events. There's no passwordless sudo, and none was used. The M2 went down at 11:54 CST and answered SSH 32 s later.

**Note:** the M2's clock is set to **Eastern time**. Its log times (12:54 EST) are the same moment as the M4's (11:54 CST).

> **Correction (2026-11-05, Phase 2):** the M2 is not set to Eastern time. Its time zone is `America/Winnipeg`, which the M2's time-zone data shows as "EST" (UTC−5); the M4 shows the same zone as "CST" (UTC−6). The two times above were still the same moment. Later that day the M4's clock moved about 1 hour ahead of real UTC; see `PHASE2_REPORT.md` §9. The original sentence is kept above.

| Check after boot | Result |
| --- | --- |
| SSD guard at boot | **Worked as designed.** 12:54:27 `ssd_guard: /Volumes/WorkSpace1T is not mounted` → `run_kiwix: not starting`. launchd retried after the 60 s throttle, and at 12:55:25 the SSD was mounted and Kiwix started. Nothing was created on the internal disk. |
| SSD | Mounted, UUID `976D912F-…2954` |
| kiwix-serve | Running from the LaunchAgent, listening only on `127.0.0.1:8090`; library loaded; `verify_kiwix.py`: 0 failures |
| Removable Volumes permission | Kept across the reboot (no new prompt) |
| Tailscale Serve | Config kept: `:8090 (tailnet only)` |
| From the M4 over the tailnet | home page 200 (0.11 s); Winnipeg article 200 |
| LAN `10.0.0.26` / `10.0.0.127` port 8090 | refused (curl exit 7) |
| AntColony | health OK, camera live, frames saving (the camera works after the reboot) |
| LKB bot | waited 5 s for its database on the SSD, then started at 17:54:33Z; scheduler running |
| LKB monitor, net-failover | running; net-failover normal, Ethernet + Wi-Fi OK |
| Closed apps (ChatGPT, Chrome, Claude) | **did not reopen** at login |
| Memory 5 min after boot | swap **0 MB**; 80% free; kiwix-serve 317 MB (after the verification searches) |
| Disk | internal 86 GB free; SSD 885 GB free |

## 13. Final acceptance and 48-hour monitoring

**Acceptance record:** Phase 1 was **approved as complete by the user on 2026-11-05**, after the reboot test (§12). The one remaining item is the 48-hour observation. It does not block approval, but it will be reported. Phase 2 has **not** been started and needs separate approval.

**48-hour monitoring** (added 2026-11-05 at the user's request):

- **What runs:** temporary LaunchAgent `com.offlinelibrary.watch48h` (every 10 min, `Background`, `Nice 10`) running `~/OfflineLibrary/scripts/watch48h.sh`.
- **What it does:** read-only checks only. It changes nothing and restarts nothing.
- **When it stops:** it does nothing after **2026-11-07 12:00 CST** (18:00 UTC). The agent itself is removed after the final report, with approval.
- **Output:** `~/Library/Logs/OfflineLibrary/phase1-48h.csv`, one row per sample.
  - Columns: SSD-guard result, swap used, free memory %, load, kiwix-serve PID / RSS / HTTP status / response ms, AntColony health exit code, LKB bot PID, LKB monitor loaded, net-failover state, SSD and internal free GB.
  - First rows (13:11 EST): guard 1, swap 0 MB, 75–76% free, Kiwix 314 MB / HTTP 200 / 2 ms, AntColony 0, LKB bot PID 516, net-failover normal, SSD 885 GB, internal 86 GB free.
- **Why the CSV is on the internal disk:** launchd's `/bin/bash` has no "Removable Volumes" permission (the first write to the SSD failed with "Operation not permitted"). Granting it would let *any* bash script reach the drive, so the small CSV (about 30 KB over 48 h) lives with the other logs. It is monitoring output, not library data. Phase 3 will decide where metrics live permanently.

**Will be reported on 2026-11-07:**

- maximum and median swap;
- minimum free memory;
- Kiwix memory range and any non-200 responses;
- any AntColony health exit ≠ 0;
- any change of LKB bot PID (a restart);
- any net-failover state other than `normal`.

**Results (2026-11-07):** monitoring passed.

- **Window:** 286 samples, 2026-11-05 13:11 → 2026-11-07 12:50 local (18:11Z → 17:50Z), no gap longer than 15 min. The script stopped at `END_EPOCH` (18:00Z, 13:00 local under the UTC−5 rule).
- **Swap:** 0 MB in every sample (maximum and median 0). Baseline after O-1 was 0.57 GB, so the "baseline +0.3 GB" criterion is met.
- **Free memory:** minimum 52 % (2026-11-05 16:03 local, during the map extraction in Phase 2), median 66 %, maximum 76 %.
- **Load (1 min):** maximum 6.56 (2026-11-05 14:12 local), usually about 2.
- **Kiwix:** HTTP 200 in all 286 samples, median 2 ms, maximum 15 ms; the same PID 945 throughout; resident memory 4–314 MB (it shrinks while idle).
- **AntColony:** health exit 0 in every sample.
- **LKB:** bot PID 516 throughout (no restart); monitor loaded in every sample. Only process presence was checked.
- **net-failover:** `normal` in every sample.
- **Disks:** SSD free 885 → 884 GB; internal free at least 86 GB (95 GB at the end).
- **SSD guard:** passed in every sample.
- **Caddy** (Phase 3 metrics, 538 samples every 5 min from 2026-11-05 16:38): HTTP 200 in all, maximum 49 ms, `overall ok` in all.
- **Kiwix's `last exit code = 3`** in `launchctl list` is from the 2026-11-05 12:54 boot: the SSD mounted after the agent started, the guard refused (`run_kiwix.sh` exits 3 by design), and launchd started it again 60 s later (12:55:25). Not a fault.

**Removal:** at the user's request on 2026-11-07, `com.offlinelibrary.watch48h` was booted out and its plist deleted from `~/Library/LaunchAgents`. The CSV, `watch48h.log`, `scripts/watch48h.sh` and `launchd/com.offlinelibrary.watch48h.plist` (git) are kept.

**Access control:** the O-4 proposal is in `ACCESS_POLICY_PROPOSAL.md`. Nothing has been changed in Tailscale.
