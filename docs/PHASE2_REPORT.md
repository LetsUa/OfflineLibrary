# Offline Library: Phase 2 Report (Docs, Maps, Backups)

Date: 2026-11-05 · Hosts: M2 (server), M4 Pro (backup) · Status: **complete; approved by the user on 2026-11-05. Phases 3 and 4 not started.**

## 1. Result

| URL (tailnet only) | What |
| --- | --- |
| `http://oleksiis-mac-mini-m2.tail0ea77d.ts.net:8095/` | Home portal: links to the library, documents and map |
| `…:8095/docs/` | Personal documents (read-only folder listing) |
| `…:8095/maps/` | Offline Manitoba map |
| `…:8090/` | Kiwix library (Phase 1, unchanged) |

Caddy serves the portal, documents and map from the external SSD. It listens only on `127.0.0.1:8095` and is shared to the tailnet by Tailscale Serve over plain HTTP. Funnel is not enabled, ACLs and grants were not changed, and LAN connections are refused.

The personal documents are backed up nightly, one way, from the M2 to the M4 Pro's internal disk as verified, dated snapshots.

## 2. Decisions applied (user, 2026-11-05)

| # | Decision |
| --- | --- |
| P2-1 | Caddy **2.11.7**, official Apple Silicon release, checksum-verified (not Homebrew; 2.11.8 and 2.11.9 were too new) |
| P2-2 | Port 8095, `127.0.0.1` only, admin API off, automatic HTTPS off, read-only, no uploads, no access logs |
| P2-3 | Folders `Books/`, `PDFs/`, `Manuals/`, `Research/`, `Personal/` |
| P2-4 | EPUBs download (no reader installed); PDFs open in the browser |
| P2-5 | Files are added with Finder via Screen Sharing, or `scp`/`rsync` over Tailscale. No web uploads, no macOS File Sharing |
| P2-6 | Nightly one-way backup M2 → M4. Never `--delete`; history is never overwritten; both sides checked; SHA-256 verification; timestamped logs; failures reported; docs only; restore tested |
| P2-6 location | **Option (a): the M4's internal disk** (`~/OfflineLibrary-backups/library-docs`). AI-Work's root is owned by `root`, and launchd scripts there would need another macOS permission |
| P2-7 | Manitoba bounding box at zoom 15 (~976 MB), with OpenStreetMap attribution |

## 3. Pre-checks

| Check | Result |
| --- | --- |
| Docs copies M4 vs M2 (DESIGN, PHASE1_REPORT, ACCESS_POLICY_PROPOSAL) | Identical SHA-256 |
| SSD identity | `WorkSpace1T`, UUID `976D912F-85D8-4D2A-B8DC-B936DB912954`, USB, SSD guard passes |
| SSD space | 885 GB free before; **884 GB after** |
| Services before | Kiwix, AntColony, LKB bot and monitor, net-failover healthy; the 48 h monitor running |

## 4. Components installed

### 4.1 Caddy (M2)

| Item | Detail |
| --- | --- |
| Source | `github.com/caddyserver/caddy/releases/download/v2.11.7/caddy_2.11.7_mac_arm64.tar.gz` |
| Verification | SHA-512 matches `caddy_2.11.7_checksums.txt` (`68f592df…bdc668e`). The archive's and checksum file's SHA-256 match GitHub's recorded digests (`cda3030e…1665`, `5d27b76b…4a90`). The Sigstore signature was not checked (`cosign` not installed) |
| Binary | `~/OfflineLibrary/bin/caddy-2.11.7/caddy`: Mach-O arm64, system libraries only, **ad-hoc signed** (like Kiwix), `v2.11.7` |
| Config | `~/OfflineLibrary/config/Caddyfile` |
| Data dirs | `XDG_CONFIG_HOME` / `XDG_DATA_HOME` = `~/OfflineLibrary/caddy-home/` (internal; nothing is written there with admin and HTTPS off) |
| Wrapper | `~/OfflineLibrary/scripts/run_caddy.sh` (SSD guard, then `exec caddy run`) |
| LaunchAgent | `com.offlinelibrary.caddy`: `RunAtLoad`, `KeepAlive`, `ThrottleInterval 60`, `ExitTimeOut 30`, `Nice 5`; log `~/Library/Logs/OfflineLibrary/caddy.log` |
| Permission | **"Removable Volumes" granted to `caddy` by the user at the M2** (2026-11-05). Before that, the LaunchAgent blocked on its first file read, as Kiwix had |
| Memory | **23 MB** physical footprint |

**Caddyfile behaviour:**

- **Global:** `admin off`, `persist_config off`, `auto_https off`, log level WARN, no access log.
- **`:8095` with `bind 127.0.0.1`.** Headers on every response: `X-Content-Type-Options nosniff`, `Referrer-Policy no-referrer`, `X-Frame-Options SAMEORIGIN`, `Server` removed.
- **Methods:** anything except GET and HEAD gets **405**. The rule is inside each `handle` block, because handle blocks run before a site-level `respond`; a site-level rule was tested and did **not** block writes.
- **`/docs/*`:** root `Library/docs`, `file_server browse`, hidden dot-files, EPUB sent as `Content-Disposition: attachment`.
- **`/tiles/*`:** root `Library/maps`, no listing, HTTP range requests.
- **Everything else:** root `Library/web`, with a strict CSP: `default-src 'self'`, `script-src 'self'`, `worker-src 'self' blob:`, `connect-src 'self'`, etc.

### 4.2 Home portal (M2 SSD)

- **Files:** `Library/web/index.html`, `portal.css`, `portal.js`.
- **Design:** responsive (one column at phone width), automatic light and dark, no external resources.
- **Library link:** points to `:8090` on whichever host the page was loaded from.

### 4.3 Documents (M2 SSD)

- **Location:** `/Volumes/WorkSpace1T/Library/docs/`.
- **Contents:**
  - the folders `Books/`, `PDFs/`, `Manuals/`, `Research/`, `Personal/`;
  - `README.txt` (how to add files, backups);
  - a hidden `.backup-canary.txt`, which every backup checks for.
- **Adding files:**
  - Finder on the M2 (Screen Sharing);
  - `scp file.pdf m2:/Volumes/WorkSpace1T/Library/docs/PDFs/`;
  - `rsync -av folder/ m2:/Volumes/WorkSpace1T/Library/docs/Research/folder/`.

### 4.4 Manitoba map

| Item | Detail |
| --- | --- |
| Data source | Protomaps daily planet build `https://build.protomaps.com/20261104.pmtiles`: basemap v4.15.2, 139.3 GB, BLAKE3 `a7374dfc…4207f` (from Protomaps' build metadata). Builds are kept for one week |
| Coverage | Rectangle **−102.05, 48.99 to −88.90, 60.01**: all of Manitoba plus border strips of Saskatchewan, Ontario, Nunavut, North Dakota and Minnesota (also part of Hudson Bay). **Zoom 0–15** (full street detail; MapLibre zooms in further from z15) |
| Tool | `pmtiles` 1.31.2 (`~/OfflineLibrary/bin/pmtiles-1.31.2/`), SHA-256 `40528f7f…0f3d` matches GitHub's digest |
| Dry runs (before download) | z13 317 MB · z14 549 MB · **z15 976 MB** |
| Result | `Library/maps/manitoba-z15-20261104.pmtiles`, **978,677,766 bytes**, SHA-256 `b214d084b5c6d49c0b6e974d72899ad9dc11420d7a720a7e6df96ff4f53759de`. Written as `.part`, then renamed. 1.0 GB transferred in 28 s |
| Integrity | `pmtiles verify` passed; header: bounds as requested, zoom 0–15, 1,563,570 tile entries, clustered |
| Data date | OpenStreetMap replication time **2026-11-04 04:00 UTC**; Planetiler 0.10.2 |
| Provenance record | `Library/manifests/maps-manifest.tsv` |

**Licences** (all shown in the viewer's "About" panel; licence texts are in `web/maps/vendor/` and `web/maps/assets/fonts/OFL.txt`):

| Component | Version | Licence | Verified by |
| --- | --- | --- | --- |
| Map data | OSM 2026-11-04 | **ODbL**; the map is a Produced Work. Attribution "© OpenStreetMap contributors" is on the map and the portal | — |
| Low-zoom features | Natural Earth | Public domain | — |
| MapLibre GL JS | **6.15.0** (2026-10-18; 6.16.0 was under two weeks old) | BSD-3-Clause | npm SHA-512 integrity |
| PMTiles JS | 4.5.0 | BSD-3-Clause | npm SHA-512 integrity |
| @protomaps/basemaps (style) | 5.7.2 | Code BSD-3; visual design CC0; icons MIT | npm SHA-512 integrity |
| Fonts (Noto Sans Regular, Medium, Italic) and sprites v4 | basemaps-assets commit `028c18f7…` | SIL OFL 1.1 (fonts); MIT-derived (sprites) | git object hashes (pinned commit, `git fsck` clean) |

**Viewer:**

- **Files:** `Library/web/maps/` (`index.html`, `map.js`, `map.css`, `vendor/`, `assets/`), 15 MB.
- **Start view:** Winnipeg, zoom 9.
- **Controls:** zoom, fullscreen, metric scale bar; position kept in the URL hash.
- **Limits:** pan is limited to the region; light or dark style follows the device.
- **Not included:** address search, routing, location (location needs HTTPS).

## 5. Verification

### 5.1 Caddy, manual run (before the LaunchAgent)

| Test | Result |
| --- | --- |
| `caddy validate` / `fmt` | valid |
| Listener | only `127.0.0.1:8095`; **port 2019 (admin API) not listening** |
| `/`, `/portal.css`, `/portal.js`, `/docs/` | 200 |
| `/.library-data-root`, `/tiles/` (listing) | 404 |
| POST/PUT/DELETE on `/`, `/docs/`, `/tiles/…` | **405**, after the fix in §4.1 |
| `/docs/` listing | 5 folders + README; the hidden canary returns 404 |
| PDF | `Content-Type: application/pdf`, no attachment header, so it opens inline |
| EPUB | `application/epub+zip` + `Content-Disposition: attachment`, so it downloads |
| Range request (docs and tiles) | 206 Partial Content |

Temporary test PDF and EPUB files were created and removed.

### 5.2 Browser test (headless Chrome via Playwright; **every non-server request blocked**)

| View | Map loaded | All tiles loaded | Map errors |
| --- | --- | --- | --- |
| Winnipeg z12, desktop, light | ✅ | ✅ | none |
| Province z5.3, desktop, light | ✅ | ✅ | none |
| Thompson z13, desktop, light | ✅ | ✅ | none |
| Winnipeg z12, phone 390 px, dark | ✅ | ✅ | none |

| Other | Result |
| --- | --- |
| Requests to anything other than the M2 | **0** (the page is fully offline) |
| JavaScript errors | **0** |
| CSP violations on the portal or map | **0**. The strict CSP is active: Playwright's own `eval` was refused |
| `/docs/` listing | Renders correctly. Caddy's built-in listing template sets its own nonce-based CSP, and the browser reports 48 harmless "inline style blocked" messages there. Cosmetic only |

The test ran once through an SSH tunnel and once over the real tailnet URL, with the same results.

### 5.3 Service and network (after the LaunchAgent)

| Test | Result |
| --- | --- |
| LaunchAgent serves all paths from the SSD | ✅ (after the permission grant) |
| `launchctl kickstart -k` | PID 15979 → 16380, serving again within 1 s |
| Tailscale Serve | `http://…:8095 (tailnet only)`; `AllowFunnel: None`; the existing 8090 entry unchanged |
| From the M4 over the tailnet | `/` 200 (0.10 s), `/docs/` 200, `/maps/` 200, tile range 206, POST 405; Kiwix `:8090` 200 |
| LAN `10.0.0.26` and `10.0.0.127`, ports **8095, 8090, 2019** | all **refused** (curl exit 7). Control: LAN SSH on port 22 reachable |
| M2 listeners | new: `caddy 127.0.0.1:8095` only. Unchanged: Kiwix 127.0.0.1:8090, AntColony 127.0.0.1 + Tailscale IP :8088, Ollama 127.0.0.1, macOS ControlCenter `*:5000/7000` and `rapportd` (pre-existing, system) |

## 6. Nightly backup (M2 → M4)

| Item | Detail |
| --- | --- |
| Script | M4 `~/OfflineLibrary/scripts/backup_docs.sh` |
| LaunchAgent | M4 `com.offlinelibrary.backup-docs`, **daily 03:30** M4 local time (a missed run happens at next wake), `Background`, `Nice 10` |
| Source | `m2:/Volumes/WorkSpace1T/Library/docs/` (pulled over `ssh m2`, Tailscale) |
| Destination | M4 `~/OfflineLibrary-backups/library-docs/` (mode 700): `snapshots/<UTC timestamp>/`, `manifests/<ts>.source.sha256` + `<ts>.snapshot.sha256`, `LATEST`, marker `.offlinelibrary-backup-root` |
| Logs | M4 `~/Library/Logs/OfflineLibrary/backup-docs-<UTC timestamp>.log` (one per run); status `backup-docs-status.json`; launchd output `backup-docs-launchd.log` |

**How each requirement is met:**

| Requirement | How |
| --- | --- |
| Never `--delete` | Every run writes a **new** snapshot folder. `rsync -a -c --link-dest=../<LATEST>` hard-links unchanged files and never writes into older snapshots. No `--delete` anywhere |
| History not overwritten without verification | The copy goes to `.inprogress-<ts>`. Only after the SHA-256 check passes is it renamed and `LATEST` updated (atomic rename). A failed check keeps it as `.failed-<ts>` |
| Both sides checked first | M4: data volume mounted + marker present. M2: the SSD guard (mount, UUID, marker) + `docs/` present, run over SSH |
| Checksum verification | `rsync -c`, then a full SHA-256 list made **on the M2**, compared byte-for-byte with one made from the snapshot; the canary must be present |
| Timestamped logs | One log per run, named by UTC timestamp |
| Failures reported | Exit 1, `"result":"failed"` in the status file, and a macOS notification on the M4 |
| No ZIMs or maps | Only `docs/` is copied |
| Retention | **Nothing is ever deleted automatically.** Pruning needs a separate, approved decision |

**Tests (2026-11-05):**

| Test | Result |
| --- | --- |
| Destination marker missing (first attempt, AI-Work) | Refused before copying; failed status; notification |
| Unreachable source (copy of the script, wrong host) | Refused before copying; failed status and log; **no snapshot created**; the real status untouched |
| Run 1 | Snapshot `20261105T221515Z`, 2 files verified |
| Added test file → run 2 | Snapshot has "version 1" |
| Changed test file → run 3 | New snapshot has "version 2"; **run 2's snapshot still has "version 1"** |
| Deleted test file at source → run 4 | New snapshot doesn't have it; **runs 2 and 3 still do** (no deletion of history) |
| Hard links | The unchanged `README.txt` is one inode with 4 links across 4 snapshots |
| Restore | Snapshot `…221633Z` copied to a separate temporary folder: its SHA-256 list **equals** the M2 source list recorded at backup time (3 files); then deleted |
| Latest snapshot vs current M2 docs | identical |
| Run via launchd (`kickstart`) | exit 0, snapshot `20261105T221713Z` verified, SSH worked without an agent |

The test file `Research/_backup-selftest.txt` was removed from the M2. It remains, as intended, in three early snapshots.

**Clock note:** the snapshot names use the **M4's** UTC clock, which is currently about **1 hour ahead** of real UTC (§9). The names sort correctly and are consistent; they'll shift back once the M4's clock is fixed.

## 7. Resources and health (end of Phase 2, M2 16:18 local)

| Measure | Before Phase 2 | After |
| --- | --- | --- |
| Swap | 0 MB | 0 MB |
| Memory free | 75–76% | 60% (Kiwix 305 MB, Caddy 23 MB) |
| SSD free | 885 GB | 884 GB (`maps/` 933 MiB, `web/` 15 MB, `docs/` 8 KB) |
| Internal disk free | 86 GB | 96 GB |
| `~/OfflineLibrary` on the M2 | 36 MB | 224 MB (downloaded archives and extracted packages kept for audit and reinstall) |
| AntColony | health 0 | health 0, camera live |
| LKB bot / monitor | PIDs 516 / 513 | same PIDs; monitor active |
| net-failover | normal | normal (Ethernet + Wi-Fi OK) |
| **48 h monitor** | running | **untouched, healthy**: 20 runs, all exit 0; every sample: swap 0, Kiwix HTTP 200, AntColony 0, LKB PID unchanged, net-failover normal, SSD guard pass; minimum free memory 52% |

## 8. Operations, recovery and rollback

| Task | Command |
| --- | --- |
| Caddy status | M2: `launchctl print gui/$(id -u)/com.offlinelibrary.caddy \| grep -E "state\|pid"` |
| Restart Caddy | M2: `launchctl kickstart -k gui/$(id -u)/com.offlinelibrary.caddy` |
| Validate config after editing | M2: `~/OfflineLibrary/bin/caddy-2.11.7/caddy validate --config ~/OfflineLibrary/config/Caddyfile --adapter caddyfile`, then restart (no live reload; the admin API is off) |
| Serve status | M2: `/Applications/Tailscale.app/Contents/MacOS/Tailscale serve status` |
| Run a backup now | M4: `launchctl kickstart gui/$(id -u)/com.offlinelibrary.backup-docs` (or run the script) |
| Backup status | M4: `cat ~/Library/Logs/OfflineLibrary/backup-docs-status.json` |
| Verify map file | M2: `~/OfflineLibrary/bin/pmtiles-1.31.2/pmtiles verify /Volumes/WorkSpace1T/Library/maps/manitoba-z15-20261104.pmtiles` and compare SHA-256 with `manifests/maps-manifest.tsv` |

**Recovery:**

| Failure | Recovery |
| --- | --- |
| Caddy crash | launchd restarts it. Logs in `~/Library/Logs/OfflineLibrary/caddy.log` |
| Documents lost on the M2 | Pick a snapshot on the M4 (`cat …/LATEST`), then `rsync -a ~/OfflineLibrary-backups/library-docs/snapshots/<ts>/ m2:/Volumes/WorkSpace1T/Library/docs/` (no `--delete`). Verify against `manifests/<ts>.source.sha256` |
| Map file damaged | Re-extract from a current Protomaps build (the dated build is kept for a week only; the result will be newer). Update the file name in `map.js` and the manifest |
| Portal or viewer damaged | Re-copy from the M4 scratch sources, or rebuild from `~/OfflineLibrary/downloads/` (npm tarballs, basemaps-assets) |
| Caddy update | New version in a new `bin/caddy-<ver>/` folder; point `run_caddy.sh` at it; **re-grant Removable Volumes at the M2** (ad-hoc signature) |
| SSD missing at boot | Caddy and Kiwix refuse to start (SSD guard) and retry every 60 s |

**Rollback of Phase 2** (data is kept unless the user asks otherwise):

1. M2: `Tailscale serve --http=8095 off`.
2. M2: `launchctl bootout gui/$(id -u)/com.offlinelibrary.caddy`, then remove `~/Library/LaunchAgents/com.offlinelibrary.caddy.plist`.
3. M4: `launchctl bootout gui/$(id -u)/com.offlinelibrary.backup-docs`, then remove its plist.
4. Kiwix (Phase 1), the 48 h monitor and all other services are independent of these steps.

## 9. Findings, limitations, risks

- **The M4 Pro's clock is about 1 hour ahead of real UTC.** sntp offset −3,595 s, while apple.com's Date header and the M2 agree. Both Macs use `America/Winnipeg` and show the same wall-clock time. The M2 treats Winnipeg as UTC−5 ("EST"); the M4 as UTC−6 ("CST"). At the reboot test (11:5x CST) both UTC clocks agreed, so the M4's clock changed later that day. **Not changed by Claude** (system setting, user's decision). Effects: the M4's UTC log and snapshot names read 1 h ahead; schedules use local time and are unaffected.
- **Correction:** `PHASE1_REPORT.md` §12 says "the M2's clock is set to Eastern time". That is wrong: its time zone is `America/Winnipeg`, which the M2 labels "EST" (UTC−5). The original text is kept; the correction is recorded there and here.
- **Ad-hoc signed Caddy.** The Removable Volumes permission is tied to this build; updates need it granted again at the M2.
- **No authentication** on the portal, documents or map. All tailnet devices are the user's own (O-4).
- **Caddy's folder listing** shows harmless inline-style CSP messages in the browser console.
- **Map:** no search, routing or location. The extract's source build expires from Protomaps after a week, so re-extraction produces a newer map, not the same file.
- **Backups grow forever** (no pruning). Hard links keep unchanged files from using extra space.
- **Backups are on the M4's internal disk.** They're off the M2 but in the same house; there's no off-site copy.
- **The 48 h monitor** keeps running until 2026-11-07 12:00 CST; its final review is still pending.
