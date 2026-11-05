# Offline Library (M2 server)

Configuration, scripts and documentation for the Offline Library on the M2 Mac mini.
Local repository only (no remote). Live data lives on /Volumes/WorkSpace1T/Library (not in git).

| Folder | Contents |
| --- | --- |
| scripts/ | ssd_guard, run_kiwix, run_caddy, download_zims, verify_kiwix, verify_zimgit, health, verify_integrity, watch48h (temporary) |
| config/ | Caddyfile |
| launchd/ | LaunchAgent plists (installed copies are in ~/Library/LaunchAgents) |
| web-src/ | Authored portal and map-viewer files. **Deployed copies** live in /Volumes/WorkSpace1T/Library/web; copy changes back here and commit |
| manifests/ | Copies of the ZIM URL list and the ZIM/map SHA-256 manifests (live copies on the SSD) |
| docs/ | DESIGN.md, PHASE1-3 reports, access policy (same files as on the M4 Pro) |

Not versioned: binaries (bin/), downloads, Caddy data, status files, logs, ZIM/PMTiles data, personal documents, backups, secrets.
