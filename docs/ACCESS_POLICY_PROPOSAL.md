# Offline Library: Tailscale Access Policy (Proposal for O-4)

Date: 2026-11-05 · Status: **decided (Scenario A). No ACLs, grants, tags or device settings have been changed, and no change is needed now.**

## 0. Decision (user, 2026-11-05)

- **All five devices are Own:** M2, M4 Pro, iPhone, iMac and **Yori's MacBook Pro** (confirmed as the user's own computer).
- **The Screen Sharing** from Yori's MacBook Pro to the M2 and M4 at ~13:10 EST **was expected**.
- **Full connectivity between all five devices is preserved.** No restrictions between own devices.
- **The Tailscale policy stays as it is.** Today every tailnet device is an own device, so goals 1–3 are already met: "trusted" = "own" = all five devices. Goal 4 is met because Serve is tailnet-only and Funnel is not enabled.
- **When the policy would need changing:** only if a device that is *not* the user's joins the tailnet, or another account is shared in. Then apply §5 with that device as the trusted-only entry. Phase 2 and Phase 4 add services on M2:8095 and M4:8792; with all-own devices, they need no policy change either.

The analysis below is kept as the record and as the template for that future case. Where it says Yori's MacBook Pro "may belong to someone else", that has been answered: it is Own.

## 1. Goals (from the user)

1. **Public knowledge library (Kiwix, M2:8090):** trusted devices in the tailnet.
2. **Personal documents (Caddy, M2:8095, Phase 2):** only the user's own devices.
3. **AI interface (Open WebUI, M4:8792, Phase 4):** only the user's own devices.
4. **No public internet access and no Funnel.**

## 2. Current tailnet (read-only, 2026-11-05 ~13:10 EST)

Tailnet `metu099@gmail.com`, MagicDNS suffix `tail0ea77d.ts.net`. No device has tags.

| Device (MagicDNS name) | Display name | Tailscale IP | OS | Registered to | Online |
| --- | --- | --- | --- | --- | --- |
| `oleksiis-mac-mini-m2` | Oleksii's Mac mini | 100.120.154.36 | macOS | metu099@gmail.com | yes (library server) |
| `oleksiis-mac-mini-m4pro` | Oleksii's Mac mini (2) | 100.92.147.27 | macOS | metu099@gmail.com | yes (AI server) |
| `iphone172` | (iPhone) | 100.112.166.74 | iOS | metu099@gmail.com | yes |
| `oleksiis-imac` | Oleksii's iMac | 100.73.11.78 | macOS | metu099@gmail.com | yes |
| `yoris-macbook-pro` | **Yori's MacBook Pro** | 100.77.124.116 | macOS | metu099@gmail.com | yes |

**Traffic observed at that moment** (TCP connections on the two servers):

| From | To | Port | Meaning |
| --- | --- | --- | --- |
| M4 Pro | M2 | 22 | SSH (Claude's sessions, deploys) |
| **Yori's MacBook Pro** | **M2** | **5900** | **Screen Sharing session open** |
| **Yori's MacBook Pro** | **M4 Pro** | **5900** | **Screen Sharing session open** |
| M4 Pro | M2 | 8090 | Kiwix tests |

**Known from earlier work** (not seen at that moment):

- M4 → M2:8088 (AntColony monitor, every 120 s);
- devices → M2:8088 (AntColony live view);
- M4 → M2:22 for LKB deploys.

**Not yet confirmed:** whether the M2's LKB bot calls the M4's Ollama (M2 → M4:11434). I didn't read LKB's `.env`, because it holds secrets. The proposed policy keeps all traffic between your own devices open, so this flow is safe either way.

## 3. The key facts

**1. All five devices are registered to the same login.** Tailscale's user and group rules (`autogroup:member`, user emails) can't tell them apart. Separating "own" from "trusted" needs one of two approaches:

- **Host aliases by Tailscale IP** (recommended now). No change to any device, and easy to undo.
- **Tags.** These change a device's ownership to the tag, and need care for personal devices. Better kept for servers later.

**2. "Yori's MacBook Pro"** was the one device whose name suggested another person, and it had Screen Sharing open to both servers. **Answered 2026-11-05: it is the user's own computer (Scenario A), and the sessions were expected.** The options were:

| | Scenario A: it is your own Mac | Scenario B: it belongs to someone else |
| --- | --- | --- |
| Own devices | M2, M4 Pro, iPhone, iMac, **Yori's MBP** | M2, M4 Pro, iPhone, iMac |
| Trusted (library only) | (none extra) | **Yori's MBP** |
| Effect today | Nothing changes for any current device | That Mac keeps the library; **loses Screen Sharing, SSH and everything else** on both servers |
| Better long-term option | — | Sign that Mac into **its own** Tailscale account, then **share only the M2** with it. It then appears as `autogroup:shared`, and can't use your identity |

**3. The iMac** is your device (it is not modified by this policy, only its network permissions are defined). Proposed: **own**.

## 4. Proposed groups

| Group | Members (**decided: Scenario A**; the Scenario B split is kept for a future non-own device) | Can reach |
| --- | --- | --- |
| **Own** | M2, M4 Pro, iPhone, iMac, **Yori's MBP** | Everything on each other, as today. This keeps SSH, Screen Sharing, AntColony, LKB and Ollama working |
| **Trusted** | Own (no extra devices today) | **M2:8090 only** (Kiwix) for any future trusted-only device |
| **Everyone else** | Future devices not listed, shared users | Nothing, until added |
| **Internet** | — | Nothing. No Funnel; Serve is tailnet-only; no router port forwarding |

| Service | Port | Own | Trusted | Others |
| --- | --- | --- | --- | --- |
| Kiwix library | M2:8090 | ✅ | ✅ | ❌ |
| Personal documents (Phase 2) | M2:8095 | ✅ | ❌ | ❌ |
| AI interface (Phase 4) | M4:8792 | ✅ | ❌ | ❌ |
| SSH, Screen Sharing, AntColony, Ollama | various | ✅ | ❌ | ❌ |

## 5. Template policy (HuJSON; **not applied and not needed while every device is Own**)

```jsonc
{
  // Device aliases by Tailscale IP. All devices share one login, so users/groups can't separate them.
  "hosts": {
    "m2":       "100.120.154.36",
    "m4pro":    "100.92.147.27",
    "iphone":   "100.112.166.74",
    "imac":     "100.73.11.78",
    "yori-mbp": "100.77.124.116"
  },

  "grants": [
    // Own devices: full access to each other (keeps every current flow working).
    // Scenario A: add "yori-mbp" to both lists.
    {
      "src": ["m2", "m4pro", "iphone", "imac"],
      "dst": ["m2", "m4pro", "iphone", "imac"],
      "ip":  ["*"]
    },
    // Trusted, not own: the Kiwix library only. Scenario A: delete this grant.
    {
      "src": ["yori-mbp"],
      "dst": ["m2"],
      "ip":  ["tcp:8090"]
    }
  ],

  // No "nodeAttrs" granting "funnel": Funnel stays impossible to enable.

  // Checked by the admin console when saving; the save is refused if any test fails.
  "tests": [
    { "src": "iphone",   "accept": ["m2:8090", "m2:8095", "m2:8088", "m4pro:8792"] },
    { "src": "m4pro",    "accept": ["m2:22", "m2:8088", "m2:8090"] },
    { "src": "m2",       "accept": ["m4pro:11434"] },
    { "src": "yori-mbp", "accept": ["m2:8090"],
                         "deny":   ["m2:22", "m2:5900", "m2:8088", "m2:8095",
                                    "m4pro:22", "m4pro:5900", "m4pro:8792", "m4pro:11434"] }
  ]
}
```

**Notes:**

- **The syntax still has to be validated.** I haven't read the tailnet's current policy (that needs the admin console or an API key; I did not create one). The console validates the file and runs the `tests` on save. If it rejects a field (for example host aliases in `tests`), adjust it there before saving.
- **Ports 8095 and 8792 are reserved in advance.** Nothing listens there yet; the rules take effect when Phases 2 and 4 add those services.
- **Limit of the Own group.** Within it, devices can reach each other on any port. The policy doesn't separate the documents and AI from your own devices' other traffic, and doesn't need to.
- **LAN exposure is separate.** Tailscale rules don't control the home network. The services stay bound to `127.0.0.1`, and Ollama's `0.0.0.0` binding on the M4 is unchanged.

## 6. Rollout (only if a non-own device is ever added; done by the user in the Tailscale admin console)

1. Admin console → **Access controls**: copy the current policy into a dated backup file.
2. Choose Scenario A or B; edit the `grants` accordingly.
3. Paste and **Save** (this runs the tests).
4. Within 5 minutes, check:
   - `ssh m2` from the M4;
   - the AntColony monitor log on the M4;
   - Kiwix on the iPhone and on Yori's MBP;
   - Screen Sharing from your usual Mac;
   - in Scenario B, that Yori's MBP **cannot** open `m2:22` or `m2:5900`.
5. **Rollback:** paste the backup and save.

**Upkeep:** an alias breaks if a device is removed and re-added (it gets a new IP). Re-check `tailscale status` after any re-login and update `hosts`.

## 7. Decisions (all answered 2026-11-05)

| # | Question |
| --- | --- |
| O-4a | ✅ Yori's MacBook Pro is **Own**; the Screen Sharing was expected (2026-11-05) |
| O-4b | ✅ The iMac is **Own**; its settings are not touched |
| O-4c | n/a (Scenario B not chosen) |
| O-4d | ✅ **Keep the current Tailscale policy.** No ACL or grant changes. Revisit only if a non-own device joins |
