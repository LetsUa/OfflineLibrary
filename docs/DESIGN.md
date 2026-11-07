# Offline Library: Design

Version 1.5 · 2026-11-07 · Status: **Phases 1, 2 and 3 complete and approved** (`PHASE1_REPORT.md`, `PHASE2_REPORT.md`, `PHASE3_REPORT.md`). Open Phase 3 acceptance items: first scheduled integrity run (2026-11-08 04:30), banner-notification check. 48 h monitoring finished 2026-11-07 with every sample healthy (`PHASE1_REPORT.md` §13); its agent was removed with the user's approval. Phases 4–5 not started.

A lightweight, offline-first personal knowledge server built from native Apple Silicon software on the existing M2 and M4 Pro. It replaces the plan to install Project NOMAD.

---

## 1. Decisions so far

| # | Decision | Date |
| --- | --- | --- |
| 1 | **Do not install Project NOMAD** on any machine (the user chose option C) | 2026-11-05 |
| 2 | Design a native alternative; nothing is installed until each phase is approved | 2026-11-05 |
| 3 | The iMac is out of scope and is never modified | 2026-11-05 |
| 4 | O-1: quit the Chrome, ChatGPT/Codex and Claude desktop apps on the M2 (**done**, §7.3) | 2026-11-05 |
| 5 | O-2: stop the orphaned Open WebUI test instance on the M4 (**done**: 1 user, 0 chats, 0 files, 0 knowledge bases; port 8791 closed; its data folder was left in place) | 2026-11-05 |
| 6 | O-3: Tailscale Serve uses **plain HTTP** on the tailnet; no HTTPS certificates | 2026-11-05 |
| 7 | Phase 1 installed: Kiwix 3.8.2 + Tier 1 on the M2 (`PHASE1_REPORT.md`) | 2026-11-05 |
| 8 | Reboot test passed: the SSD guard held Kiwix until the SSD mounted, and all services recovered (`PHASE1_REPORT.md` §12) | 2026-11-05 |
| 10 | **O-4 decided: all five tailnet devices are Own** (M2, M4 Pro, iPhone, iMac, Yori's MacBook Pro); full connectivity between them; **no Tailscale ACL or grant changes** (`ACCESS_POLICY_PROPOSAL.md` §0) | 2026-11-05 |
| 11 | **Phase 2 stays on hold until the 48 h monitoring results (ending 2026-11-07 12:00 CST) are reviewed** | 2026-11-05 |
| 9 | **Phase 1 accepted as complete by the user.** 48 h monitoring (`com.offlinelibrary.watch48h`) runs until 2026-11-07 12:00 CST; final numbers then (`PHASE1_REPORT.md` §13) | 2026-11-05 |
| 12 | **Phase 2 approved to start** by the user before the 48 h review (supersedes #11); the monitor stays untouched | 2026-11-05 |
| 13 | Phase 2 decisions P2-1…P2-7: Caddy 2.11.7 official release; 127.0.0.1:8095, admin/auto-HTTPS off, read-only; folders Books/PDFs/Manuals/Research/Personal; EPUB download-only; files added by Finder/scp/rsync; nightly one-way docs backup M2 → M4; Manitoba bbox at zoom 15 (`PHASE2_REPORT.md` §2) | 2026-11-05 |
| 14 | Docs backup destination: **option (a), the M4's internal disk** `~/OfflineLibrary-backups/library-docs` (not AI-Work: root-owned, would need another macOS permission) | 2026-11-05 |
| 15 | "Removable Volumes" permission granted to `caddy` on the M2 by the user | 2026-11-05 |
| 16 | **Phase 2 approved as complete by the user** | 2026-11-05 |
| 17 | **Phase 3 approved to start**; decisions P3-1…P3-7 approved (health status and metrics on the M2's internal disk; separate M4 monitor (O-6); notifications on state changes only; thresholds; 5-min polling, 15-min staleness; weekly integrity check Sunday 04:30 over SSH; local git repositories with initial commits on both Macs) (`PHASE3_REPORT.md` §2) | 2026-11-05 |
| 18 | **Phase 3 approved as complete by the user**, with open acceptance items: fix the M4 clock (report any change first), recheck schedules and backup age afterwards, confirm the notification banner on the next natural state change; `com.offlinelibrary.watch48h` stays until 2026-11-07 12:00 CST and its removal needs separate approval | 2026-11-05 |
| 19 | **48 h monitoring reviewed; `com.offlinelibrary.watch48h` removed** at the user's request (bootout, plist deleted from `~/Library/LaunchAgents`). Kept: its CSV and log, `scripts/watch48h.sh` and `launchd/com.offlinelibrary.watch48h.plist` in git | 2026-11-07 |

**Why NOMAD was rejected** (Phase 1 audit, 2026-11-05):

- **Unsupported platform.** NOMAD officially supports only Debian on x86-64. Its three own images (admin, updater, disk-collector) are published for `linux/amd64` only. The ARM64 pull request (#419) was closed unmerged. On Apple Silicon it would run under emulation.
- **Too heavy for the M2.** Docker Desktop's VM, emulation and NOMAD's MySQL, Redis and admin stack would add about 3 GB to an 8 GB machine that already uses 3.2 of 4 GB of swap.
- **Broad privileges.** Two containers get the Docker socket. Apps it launches publish ports on all interfaces, while the M2's firewall is off.

---

## 2. Requirements and how they are met

| Requirement | Met by |
| --- | --- |
| Offline Wikipedia | Kiwix (`kiwix-serve`) with ZIM files on the M2 |
| Educational resources | Kiwix ZIMs: LibreTexts, Wikibooks, Wikiversity, devdocs |
| Survival and emergency references | Kiwix ZIMs: Ready.gov, CDC, post-disaster, water, food, medical libraries, iFixit |
| Books and PDFs | Caddy folder listing on the M2 (your own files); Gutenberg ZIMs in Kiwix |
| Offline maps | Protomaps PMTiles extract plus a MapLibre viewer, served by Caddy; Organic Maps on phones for navigation |
| AI using the existing Ollama | Open WebUI on the M4, talking to the M4's Ollama on localhost |
| RAG over local documents | Open WebUI knowledge bases (built-in vector store), embeddings by the existing `bge-m3` |
| Qdrant considered | Optional in Phase 5; not needed at first (§5) |
| No duplicate models | Only existing models are used: `gemma4:12b` (chat), `bge-m3:latest` (embeddings) |
| M2 stays light | About 0.1–0.3 GB added on the M2 (§7) |
| Native ARM64, no Docker Desktop | Every component has a native macOS arm64 build (§5) |
| Large data on `/Volumes/WorkSpace1T` | All library data under `/Volumes/WorkSpace1T/Library` (§6) |
| Existing services preserved | No changes to AntColony, the LKB bot, net-failover, Ollama, SSH or the firewall |
| Tailscale-only access | Services bind `127.0.0.1`; shared to the tailnet with Tailscale Serve (§4) |
| Automatic startup | User LaunchAgents with `RunAtLoad` and `KeepAlive`; the M2 auto-logs in and restarts after power loss |
| Persistent storage, backups, health checks, monitoring | §8 |

---

## 3. Architecture

```
 Your devices (phone, laptops) ──Tailscale only──┐
                                                  │  tailscale serve (tailnet only, never Funnel)
 ┌──────────────── M2 (always on, 8 GB) ──────────▼──────────────┐
 │ kiwix-serve  127.0.0.1:8090  ZIM library + full-text search   │
 │ Caddy        127.0.0.1:8095  /        home page                │
 │                              /docs/   PDFs and books (browse)  │
 │                              /maps/   MapLibre + .pmtiles      │
 │                              /health.json  status file         │
 │ library-health (launchd, every 5 min) → status + metrics      │
 │ data: /Volumes/WorkSpace1T/Library                             │
 │ AntColony / LKB bot / net-failover: unchanged                  │
 └────────────────────────────────────────────────────────────────┘
        ▲ nightly: M4 pulls docs/ (rsync over `ssh m2`)
        ▼ nightly: M4 pushes Open WebUI backup to the M2's SSD
 ┌──────── M4 Pro (24 GB) ───────────────────────────────────────┐
 │ Open WebUI   127.0.0.1:8792 → tailscale serve                 │
 │   login required, sign-up off; built-in vector store          │
 │   knowledge base built from the mirrored docs/                │
 │   Phase 5: tool that queries the M2's Kiwix search            │
 │ Ollama (existing, unchanged) 11434: gemma4:12b, bge-m3        │
 │ Qdrant: optional, Phase 5 (127.0.0.1:6333)                    │
 │ library-monitor: polls the M2's /health.json                  │
 └───────────────────────────────────────────────────────────────┘
```

**Failure behaviour:**

- **M4 off or busy:** the whole library, docs and maps keep working on the M2. Only AI chat stops.
- **M2 off:** the M4 keeps answering from its own index and its mirror of the documents. The Kiwix library is unavailable.
- **SSD not mounted on the M2:** the library services refuse to start and log the reason (§6.2). Nothing is written to the internal disk.

---

## 4. Network and security

**Bindings (all ports confirmed free on 2026-11-05):**

| Host | Service | Bind | Tailnet access |
| --- | --- | --- | --- |
| M2 | kiwix-serve | 127.0.0.1:8090 | **Live:** `http://oleksiis-mac-mini-m2.tail0ea77d.ts.net:8090/` (use the host name; the bare Tailscale IP returns 404) |
| M2 | Caddy | 127.0.0.1:8095 | **Live:** `http://oleksiis-mac-mini-m2.tail0ea77d.ts.net:8095/` (portal, `/docs/`, `/maps/`, `/tiles/`) |
| M4 | Open WebUI | 127.0.0.1:8792 | `tailscale serve` → port 8792 |
| M4 | Qdrant (optional) | 127.0.0.1:6333 | none (local only) |

**Rules:**

1. **Nothing binds `0.0.0.0`.** Both Macs have the macOS firewall off, so any all-interfaces listener is open to the home LAN.
2. **Tailscale Serve only, never Funnel.** Funnel publishes to the internet. No router port forwarding.
3. **Kiwix and Caddy have no login.** Every device in the tailnet can reach them. Since O-4 (2026-11-05), every tailnet device is the user's own, so the personal documents (`/docs/`, Phase 2) are limited to own devices without an ACL change. If a non-own device ever joins, apply the template in `ACCESS_POLICY_PROPOSAL.md` first.
4. **Open WebUI requires a login.** The first account is the admin; then `ENABLE_SIGNUP=false`.
5. **Existing settings are not changed:** Ollama on the M4 keeps `OLLAMA_HOST=0.0.0.0`, and AntColony keeps its direct Tailscale-IP binding. Changing either is a separate decision.

**Tailscale Serve mode (O-3, decided 2026-11-05): plain HTTP on the tailnet** (`tailscale serve --http=<port>`). Traffic is already encrypted by WireGuard. No admin-console change is needed, and no machine names go into public Certificate Transparency logs.

Both Macs run Tailscale 1.102.x. **Check the exact `serve` flags against that version before Phase 1.**

---

## 5. Component comparison

| Component | Role | Native arm64 | RAM | Verdict |
| --- | --- | --- | --- | --- |
| **Kiwix** `kiwix-serve` 3.8.2 | ZIM library and search | Yes: official `kiwix-tools_macos-arm64-3.8.2` (ad-hoc signed, not notarized) | **239 MB idle, 317 MB after searches (measured with Tier 1)** | **Installed, M2** |
| **Caddy** 2.11.7 | Static site, folder browsing, range requests for PMTiles | Yes: official GitHub `mac_arm64` release (ad-hoc signed); not Homebrew | **23 MB measured** | **Installed, M2** |
| **PMTiles + MapLibre GL JS** | Offline vector maps | Yes: `pmtiles` 1.31.2 CLI; MapLibre 6.15.0, PMTiles 4.5.0, basemaps 5.7.2 vendored | Caddy's only | **Installed, M2** (Manitoba z15, 976 MB) |
| **Open WebUI** | Chat, knowledge bases, tools | Yes: Python 3.11/3.12 via uv | **About 564 MB measured** (idle, footprint of v0.11.4 on this M4); 1.9 GB on disk | **Use, M4** |
| **Qdrant** 1.20.0 | Vector DB | Yes: `qdrant-aarch64-apple-darwin` | About 100–300 MB plus the index, estimate | **Optional, Phase 5** |
| **RAGFlow** | Document parsing and RAG | Docker only | 16 GB minimum | Rejected: too heavy |
| **AnythingLLM** | Document chat | Desktop app (single user); multi-user server and access settings are Docker-only | 16 GB recommended | Rejected: duplicates Open WebUI and needs Docker to serve others |
| **Calibre-Web / Kavita** | Book catalogue UI | Calibre-Web via Python; Kavita arm64 build | 100–300 MB | Later, only if the folder listing isn't enough |
| **NOMAD** | All-in-one | No (amd64 images, Debian installer) | About 3 GB on a Mac | Rejected (§1) |
| LKB (existing) | YouTube → SQLite → Ollama | Yes | Already running | Kept separate; not merged |

**Why no Qdrant at first.** Open WebUI's built-in vector store (Chroma, embedded in the same process) needs no separate service. For a personal document library it is enough. Add Qdrant only if any of these happens:

- the index passes roughly 100,000 chunks;
- search slows down noticeably;
- another program (for example LKB) needs to query the same vectors.

**Models (no new downloads):**

| Use | Model | Reason |
| --- | --- | --- |
| Chat | `gemma4:12b` | The model LKB's jobs already use, so library chats don't evict it |
| Embeddings | `bge-m3:latest` | Multilingual (English, Ukrainian, Russian); already present |
| Avoid for chat | `qwen3-coder:30b*` | About 18–22 GB; evicts every other model (see the `claude-local` notes) |

NOMAD expected `nomic-embed-text:v1.5`. This design doesn't use NOMAD, so no new embedding tag is pulled.

---

## 6. Storage

### 6.1 Layout on the M2

```
/Volumes/WorkSpace1T/Library/        (SSD, 905 GB free on 2026-11-05)
  .library-data-root                 marker file (see 6.2)
  zim/                               ZIM files + library.xml
  docs/                              Books/ PDFs/ Manuals/ Research/ Personal/ + README.txt (irreplaceable)
  maps/                              manitoba-z15-20261104.pmtiles (viewer, fonts, sprites in web/maps/)
  web/                               home page, map viewer (static)
  manifests/                         ZIM list with URLs + SHA-256
  metrics/                           (not used: health metrics live on the M2's internal disk, P3-1)
  backups/open-webui/                nightly Open WebUI backups from the M4

~/OfflineLibrary/                    (M2, internal disk: code and config only)
  bin/  scripts/  launchd/  Caddyfile  docs/
~/Library/Logs/OfflineLibrary/       logs (internal disk, so a missing SSD is still logged)
```

### 6.2 SSD guard

The same pattern AntColony uses. Every wrapper script, sync job and backup job checks two things before it starts:

1. `/Volumes/WorkSpace1T` is mounted with Volume UUID `976D912F-85D8-4D2A-B8DC-B936DB912954`.
2. `.library-data-root` exists.

If either check fails, it exits non-zero and logs the reason. Without this, a job that runs while the SSD is unmounted could create `/Volumes/WorkSpace1T/...` on the internal disk.

### 6.3 On the M4

```
/Volumes/AI-Work/OfflineLibrary/     (409 GB free on 2026-11-05)
  open-webui/data/                   DATA_DIR (webui.db, uploads, vector store)
  docs-mirror/                       one-way copy of the M2's docs/
  backups/library-docs/              (not used: docs backups live on the M4's internal disk, ~/OfflineLibrary-backups/library-docs, decision #14)
```

Open WebUI's data goes on `/Volumes/AI-Work`, never under `/private/tmp`. The orphaned test instance shows what happens otherwise: its data sits in a folder that macOS purges.

---

## 7. Content and resource budget

### 7.1 Content tiers

Sizes are from the NOMAD content catalog (editions 2024–2026). Kiwix's download server returned 403 to scripted listings. **Confirm each size before downloading.**

| Tier | Contents | Size |
| --- | --- | --- |
| **1 Essentials** (**installed 2026-11-05: 21.44 GB, 10 files**; Medicine is the 2026-10 edition) | Wikipedia `en_all_mini` 12.5 GB; Wikipedia Medicine (maxi) 2.0; iFixit 3.4; Ready.gov 2.4; post-disaster 0.64; medical library 0.07; water 0.02; food preparation 0.10; knots 0.03; CDC 0.17 | **≈ 21 GB** |
| **2 Full** | Wikipedia `en_all_nopic` 52.7 GB **or** `en_all_maxi` 124 GB; LibreTexts (8 subjects + medicine) 13.2; Wikibooks (no pictures) 3.1; Gutenberg Agriculture 4.3 | **+73 GB or +145 GB** |
| Maps | Manitoba extract | **Not verified**; estimate 0.3–1 GB. Measure with a dry run of `pmtiles extract` before downloading |
| Other languages | Ukrainian or Russian Wikipedia | Unknown; decision O-5 |

### 7.2 RAM, CPU and disk

| Host | Component | RAM | CPU | Disk |
| --- | --- | --- | --- | --- |
| M2 | kiwix-serve | **0.24–0.32 GB measured** | 0% idle; short bursts on search | ZIMs only (21.4 GB) |
| M2 | Caddy | **0.02 GB measured** | ~0 | < 100 MB (+ 15 MB web, 933 MiB map) |
| M2 | library-health (every 5 min) | ~0 resident | ~0 | metrics < 50 MB/year |
| **M2 total** | | **≈ 0.33 GB measured** (Kiwix 0.30 + Caddy 0.02) | negligible | 22.4 GB (Tier 1 + map) up to ~170 GB |
| M4 | Open WebUI | **0.56 GB measured** | low | 1.9 GB + data |
| M4 | gemma4:12b while answering | ~8 GB, shared with LKB | GPU | existing |
| M4 | bge-m3 while indexing | ~1.2 GB | GPU | existing |
| M4 | Qdrant (optional) | 0.1–0.3 GB | low | ~1–2 GB per 10,000 pages (estimate) |

### 7.3 Baseline (2026-11-05, before any change)

| Host | Measurement |
| --- | --- |
| M2 | Swap 3.17 of 4 GB used; memory free 45–51%; load ~2.1; AntColony health OK; LKB bot, LKB monitor and net-failover loaded |
| M2 | Largest users: Chrome, ChatGPT/Codex and Claude desktop apps (about 1.5 GB combined) |
| M4 | Swap 10.8 of 12 GB used; memory free 80%; LKB workers running; an orphaned Open WebUI test instance on 127.0.0.1:8791 (stopped later the same day, O-2) |
| **M2 after O-1** (same day, apps quit) | **Swap 0.57 GB used (now 2 GB allocated); memory free 72%**; AntColony health OK; LKB bot, AntColony server and net-failover still loaded. **This is the baseline for Phase 1** |

---

## 8. Reliability

### 8.1 Automatic startup

User LaunchAgents in `~/Library/LaunchAgents`. These apply to the user's GUI session, which matches the existing agents. The M2 auto-logs in, restarts after power loss and never sleeps.

| Label | Host | Runs |
| --- | --- | --- |
| `com.offlinelibrary.kiwix` | M2 | **Installed.** wrapper (SSD guard) → `kiwix-serve --address=127.0.0.1 --port=8090 --library …/zim/library.xml --monitorLibrary --threads=2 --blockexternal --nodatealiases --skipInvalid` |
| `com.offlinelibrary.caddy` | M2 | **Installed.** wrapper `run_caddy.sh` (SSD guard) → `caddy run --config ~/OfflineLibrary/config/Caddyfile` |
| `com.offlinelibrary.health` | M2 | **Installed (Phase 3).** `scripts/health.sh` every 300 s; writes `~/OfflineLibrary/status/health.json` + daily metrics on the internal disk |
| `com.offlinelibrary.openwebui` | M4 | pinned Open WebUI (`uv tool`, Python 3.12) on 127.0.0.1:8792 |
| `com.offlinelibrary.backup-docs` | M4 | **Installed (Phase 2).** Daily 03:30: verified, dated snapshot of the M2's `docs/` (`backup_docs.sh`). The Open WebUI backup part of the planned `com.offlinelibrary.sync` remains Phase 4 |
| `com.offlinelibrary.monitor` | M4 | **Installed (Phase 3).** `scripts/monitor.py` every 300 s: polls the M2's `/health.json` + local backup status; notifies on state changes only (separate from the AntColony monitor, O-6) |
| `com.offlinelibrary.integrity` | M4 | **Installed (Phase 3).** Sunday 04:30: `run_integrity.sh` → `verify_integrity.sh` on the M2 over SSH (SHA-256 of all ZIMs + map); shares a job lock with the backup |

All agents use `KeepAlive` and `ThrottleInterval 60`. **Check the exact CLI flags against the pinned versions** at install time.

**Open WebUI environment:**

- `DATA_DIR=/Volumes/AI-Work/OfflineLibrary/open-webui/data`
- `OLLAMA_BASE_URL=http://127.0.0.1:11434`
- `RAG_EMBEDDING_ENGINE=ollama`
- `RAG_EMBEDDING_MODEL=bge-m3:latest`
- `OFFLINE_MODE=true`
- `HF_HUB_OFFLINE=1`
- `ENABLE_SIGNUP=false` (after the admin account exists)
- `WEBUI_SECRET_KEY` from a mode-600 file

**Version pinning:** kiwix-tools 3.8.2, Qdrant 1.20.0, and Open WebUI pinned at install time (0.11.4 is known to work on this M4). Nothing auto-updates.

### 8.2 Health checks

`health.sh` on the M2, every 5 minutes, read-only:

| Check | Degraded | Unhealthy |
| --- | --- | --- |
| SSD guard (mount, UUID, marker) | — | fails |
| Kiwix on 127.0.0.1:8090 | > 2 s | no HTTP 200 |
| Caddy on 127.0.0.1:8095 | > 2 s | no HTTP 200 |
| Swap used (2 consecutive samples) | > 1 GB | > 2 GB |
| Memory free (2 consecutive samples) | < 25% | < 15% |
| SSD free | < 50 GB | < 20 GB |
| Internal disk free | < 20 GB | < 10 GB |
| Any log over 50 MB | yes | — |
| Integrity (weekly) | last OK run > 8 days ago | last run failed or refused |
| AntColony, LKB, net-failover | observed only (`"observed"` in health.json); never affect the level or get acted on | |

**As built (Phase 3, approved thresholds P3-4).** Results go to `~/OfflineLibrary/status/health.json` on the M2's **internal disk** (P3-1: launchd's bash can't write the SSD, and no broad permission was granted). Caddy serves it at `/health.json`. Exit codes: 0 OK, 1 degraded, 2 unhealthy. The M4 monitor alerts on state changes only. It reports "stale" when the status is older than 15 minutes by the M2's own HTTP `Date` header, and "unreachable" after 2 failed polls. Alerts: log + macOS notification on the M4; no Telegram (P3-3). Details: `PHASE3_REPORT.md` §4.

### 8.3 Resource monitoring

`health.sh` appends one row per run to `~/Library/Logs/OfflineLibrary/metrics/YYYY-MM-DD.csv` on the M2's internal disk (P3-1; kept 90 days):

- timestamp;
- swap used;
- memory-pressure free %;
- overall level, SSD guard, Kiwix and Caddy HTTP code and response ms;
- SSD and internal free GB; AntColony exit, LKB bot PID, net-failover state (observed).
- (Phase 1's 48 h monitor wrote its own separate CSV, 2026-11-05 to 2026-11-07; finished and its agent removed.)

**Phase 1 acceptance** compares 48 hours of this data with the baseline in §7.3.

### 8.4 Backups

| Data | Replaceable? | Backup | Where | Keep |
| --- | --- | --- | --- | --- |
| ZIM files, map extracts | Yes (re-downloadable) | Manifest only (URL + SHA-256) | `manifests/` + a copy on the M4 | always |
| `docs/` (your files) | **No** | **Implemented:** nightly one-way pull to the M4, new dated snapshot per run (`--link-dest`, never `--delete`), SHA-256 verified before promotion | M4 `~/OfflineLibrary-backups/library-docs` | **all snapshots kept** (pruning needs approval) |
| Open WebUI data | No (accounts, chats, index) | Nightly: `sqlite3 .backup` of `webui.db` + copy of the uploads and vector store with the service briefly stopped | M4 → `/Volumes/WorkSpace1T/Library/backups/open-webui` | 7 daily + 4 weekly |
| Config (`~/OfflineLibrary`, plists, Caddyfile) | Rebuildable | **Local git repository on each Mac** (Phase 3; no remote). Binaries, datasets, documents, backups and secrets are excluded | both Macs | git history |

**Other rules:**

- Backups are never deleted automatically until the retention script has been reviewed and approved.
- Every job checks the SSD guard on both ends.

### 8.5 Recovery

| Failure | Recovery |
| --- | --- |
| A service crashes | launchd restarts it; it shows in health and the log |
| M2 SSD fails | Replace the SSD; restore `docs/` from the M4 snapshot; re-download ZIMs from the manifest and verify checksums |
| M4 data lost | Reinstall the pinned Open WebUI; restore `webui.db` and the data folder from the M2 backup |
| Bad update | Return to the previous pinned version (one-line change in the plist or `uv tool` command) |
| Restore drill | Once per phase 4 acceptance: restore Open WebUI into a temporary folder and open it on another port |

### 8.6 Routine operations

| Task | Command (planned) |
| --- | --- |
| Status | M2: `cat ~/OfflineLibrary/status/health.json` (or `…:8095/health.json`); M4: `cat ~/OfflineLibrary/status/monitor-state.json` (a combined `libctl.sh` was not built) |
| Stop or start one service | `launchctl bootout` / `bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.offlinelibrary.<name>.plist` |
| Add a ZIM | download → verify SHA-256 → `kiwix-manage library.xml add <file>` → update the manifest; picked up by `--monitorLibrary` without a restart |
| Update a component | change the pinned version → restart that agent → check health |

---

## 9. AI and RAG design

**Your documents:**

1. You add files to the M2's `docs/`.
2. The M4 mirrors them nightly.
3. A small ingest script adds new or changed files to an Open WebUI knowledge base ("Library") via its API. **Check the endpoints against the pinned version.**
4. Removed files are flagged for review, not deleted automatically.

**Wikipedia and other ZIMs are not embedded.** Indexing all of Wikipedia would mean millions of chunks, which is too slow and too large for this setup. Instead, Phase 5 adds an Open WebUI tool that calls `kiwix-serve`'s search on the M2 and passes the top results to the model as context.

**Answers cite their sources:**

- the document name for knowledge-base answers;
- the Kiwix article link for library answers.

**When the M4 is busy** with LKB jobs or `claude-local`, chat may be slow or need to wait for a model to load. Library browsing on the M2 is unaffected.

---

## 10. Phased plan

Each phase needs separate approval and has a rollback.

| Phase | Work | Acceptance | Rollback |
| --- | --- | --- | --- |
| **0. Prepare** (decisions) | O-1 ✅, O-2 ✅, O-3 ✅, O-4 ✅, O-6 ✅, O-7 ✅ (2026-11-05); O-5 open | Decisions recorded here | — |
| **1. Library core** ✅ complete and accepted 2026-11-05; reboot test passed; 48 h monitoring passed 2026-11-07 (swap 0 MB vs baseline 0.57 GB) | Install kiwix-tools 3.8.2 (arm64) on the M2; create `Library/` + marker; download **Tier 1** (~21 GB) with checksums; LaunchAgent + SSD guard; `tailscale serve` for 8090 | Opens on your phone over Tailscale; full-text search works; nothing listens on the LAN; survives a reboot; after 48 h swap is no worse than baseline +0.3 GB and AntColony/LKB stay healthy | Bootout and remove the agent; `tailscale serve` off; data stays on the SSD |
| **2. Docs and maps** ✅ complete and approved 2026-11-05 (`PHASE2_REPORT.md`) | Caddy LaunchAgent; home portal; `docs/` folders; Manitoba PMTiles z15 + vendored MapLibre viewer; Tailscale Serve :8095; nightly docs backup to the M4 | Portal, docs and map work over the tailnet with all internet requests blocked; LAN refused; backup + restore verified | Bootout Caddy and backup agents; `serve --http=8095 off`; data stays |
| **3. Reliability** ✅ complete and approved 2026-11-05 (`PHASE3_REPORT.md`; open items: M4 clock, banner check) | M2 `health.sh` + `/health.json` + daily metrics; M4 monitor (state-change notifications); weekly SHA-256 integrity check over SSH; job lock with the backup; local git on both Macs | Healthy, stale, failed-check, deduplication, recovery, integrity and lock-conflict tests passed with fixtures; real integrity run: 11 files OK | Bootout the health, monitor and integrity agents; data and git history stay |
| **4. AI** | Pinned Open WebUI on the M4 (data on AI-Work, login, sign-up off); "Library" knowledge base from the docs mirror; nightly sync and backups; restore drill | An answer cites the right document; the restore drill succeeds; LKB jobs unaffected | Bootout the agent; data stays on AI-Work |
| **5. Extras** (each optional) | Kiwix search tool in chat; Qdrant if needed (§5); Tier 2 content; a book catalogue UI | Each has its own check | Per item |

---

## 11. Open decisions

| # | Decision | Options | Recommendation |
| --- | --- | --- | --- |
| O-1 | Free memory on the M2 | Quit the desktop apps / leave them | **Decided: quit** (done 2026-11-05). They may reopen after a reboot if they are login items |
| O-2 | Orphaned Open WebUI on the M4 | Stop it / keep it | **Decided: stop** (done 2026-11-05) |
| O-3 | Tailscale Serve mode | Plain HTTP / HTTPS certificates | **Decided: plain HTTP** (2026-11-05) |
| O-4 | Who in the tailnet can reach what | `ACCESS_POLICY_PROPOSAL.md` | **Decided 2026-11-05:** all five devices are Own (Yori's MacBook Pro is the user's; its Screen Sharing was expected). Full connectivity kept; **no ACL/grant changes**. The template in that file applies only if a non-own device ever joins |
| O-5 | Wikipedia edition and languages | `mini` only (Tier 1) / `nopic` / `maxi`; plus Ukrainian or Russian | Start with `mini`; decide on more after 2 weeks of use |
| O-6 | Where the M4 monitor lives | New agent / extend `~/antcolony-monitor` | **Decided 2026-11-05 (P3-2): new separate agent** `com.offlinelibrary.monitor`; the AntColony monitor unchanged |
| O-7 | Map region | Manitoba / Canada / custom | **Decided 2026-11-05:** Manitoba bounding box −102.05, 48.99 to −88.90, 60.01 at zoom 15 |

---

## 12. Risks and limitations

- **AI depends on the M4.** No chat when it is off or its memory is busy (swap was 10.8/12 GB at baseline).
- **The M2's memory gain may not last.** The quit apps may reopen after a reboot or when someone uses the M2's desktop. The Phase 1 health check watches swap.
- **No authentication on Kiwix or Caddy.** Tailscale membership and ACLs are the only control.
- **Map scope.** The viewer only displays the map: no offline address search, routing or geocoding. Use Organic Maps on phones for those.
- **Wikipedia is not in RAG.** Chat uses Kiwix search results, not semantic search over Wikipedia.
- **Unverified sizes.** ZIM sizes come from a third-party catalog, and the map size is an estimate. Confirm before downloading.
- **Open WebUI upgrades** sometimes change settings or APIs. It is pinned, and upgrades get a backup first.
- **The Kiwix binary is ad-hoc signed.** Its "Removable Volumes" permission (granted at the M2 on 2026-11-05) is tied to this build, so every Kiwix update needs it granted again at the M2's screen.
- **M4 clock (fixed 2026-11-05).** Manitoba moved to permanent UTC−5 on 2026-10-31 (IANA tz 2026e). The M4 was on tz 2026c with its clock set about 1 h forward by hand. The user rebooted the M4 (tz 2026f now active) and turned automatic time back on; offset now −0.0002 s. First scheduled runs after the fix still to be confirmed (`PHASE3_REPORT.md` §11.5). Note: the M4 has FileVault on and no auto-login, so every reboot needs an unlock at the machine.
- **Caddy is ad-hoc signed** like Kiwix: its Removable Volumes permission must be granted again after an update.
- **The PDF collections (zimgit ZIMs) are not full-text searchable in Kiwix.** Documents are found by title in each collection's page.
- **Kiwix's default download server was very slow** (about 35 KB/s on 2026-11-05). Use a listed mirror and verify against download.kiwix.org's `.sha256`.
- **macOS-specific behaviour.** LaunchAgents need the auto-logged-in GUI session (already the case on the M2). Major macOS updates can reset login items or permissions, so re-check health after each one.

---

## 13. Sources and measurements

| Item | Source | Checked |
| --- | --- | --- |
| NOMAD platform, compose, images | github.com/Crosstalk-Solutions/project-nomad @ `54ee30a` (2026-10-05); ghcr.io image manifests (amd64 only); PR #419 closed | 2026-11-05 |
| ZIM sizes | NOMAD `collections/wikipedia.json`, `collections/kiwix-categories.json`; Tier 1 confirmed from the official `.meta4` files at download | 2026-11-05 |
| kiwix-tools macOS arm64 3.8.2 | mirror.download.kiwix.org/release/kiwix-tools/ | 2026-11-05 |
| Qdrant 1.20.0 `aarch64-apple-darwin` | GitHub releases API | 2026-11-05 |
| Open WebUI: Python 3.11/3.12, macOS support | docs.openwebui.com/getting-started/quick-start/ | 2026-11-05 |
| Open WebUI 564 MB footprint, 1.9 GB disk | `vmmap` and `du` on the M4 instance (v0.11.4) | 2026-11-05 |
| RAGFlow: 4 cores, 16 GB RAM, 50 GB disk, Docker | ragflow.io/docs; project README | 2026-11-05 |
| AnythingLLM: 16 GB recommended; access settings Docker-only | docs.anythingllm.com (system requirements; security and access) | 2026-11-05 |
| M2 and M4 baseline, ports, disks, Tailscale | Read-only checks over `ssh m2` and locally | 2026-11-05 |
