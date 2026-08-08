# Sub-App Spec — Wi-Fi Security Checker

Second sub-app (Phase 3). Assesses the safety of the Wi-Fi network you are on — or are
about to join — against a local vulnerability dataset, and explains *why* a network is
risky in plain language before you trust it with traffic.

**Read the platform-reality section first.** The original ask ("list all Wi-Fi networks
within range, inspect one before connecting") is **not implementable on iOS** under this
project's constraints. That is an Apple platform restriction, not a design choice. The
spec below delivers the *intent* of the request — know whether a network is safe before
you trust it — through the paths iOS actually permits.

---

## 1. Platform reality: what iOS allows (researched 2026-08-01)

### 1.1 Listing nearby networks — not possible

There is **no public iOS API to enumerate nearby Wi-Fi access points.** Unlike Android
(`WifiManager.getScanResults()`), iOS exposes no scan list to third-party apps.

The only API that ever sees a scan list is `NEHotspotHelper`
(`filterScanList`), and it is unusable here on three independent counts:

1. It requires the **managed** `com.apple.developer.networking.HotspotHelper`
   entitlement, granted only by written application to Apple, case-by-case.
2. Apple restricts it explicitly to hotspot-provider integration. Apple's own guidance
   states it is "only useful for hotspot integration" and that both technical and
   business restrictions prevent its use for other tasks — **Wi-Fi-based location and
   general network inspection are named as disallowed uses.** A security-scanner app is
   exactly the category Apple refuses.
3. It only fires while the user is in the system Wi-Fi settings page — not on demand
   from our UI.

Flutter packages do not change this. `wifi_scan` lists iOS as a supported platform but
ships a **stub implementation with "sane returns"** on iOS, documenting "no public API,
requires special entitlements from Apple." Adopting it would yield an empty list on
device — a dependency that buys nothing.

**Consequence: the "list all networks in range" screen cannot be built for iOS.** Any
plan promising it is promising a permanently empty list.

### 1.2 Inspecting the *current* network — possible, with a caveat

`NEHotspotNetwork.fetchCurrent()` (iOS 14+) returns the **connected** network's `ssid`,
`bssid`, `signalStrength`, and — since iOS 15 — **`securityType`**. This is the load-bearing
API for this sub-app: `securityType` is precisely the "is this network secured" signal the
request asks for.

`NEHotspotNetworkSecurityType` cases: `open`, `wep`, `personal` (WPA/WPA2/WPA3-PSK),
`enterprise` (EAP), `unknown`. Note it **cannot distinguish WPA2 from WPA3** — a documented
Apple limitation with no workaround. The UI must not claim a WPA2/WPA3 verdict it cannot
substantiate.

**The caveat — and it is a blocker for this repo.** `fetchCurrent` requires the
`com.apple.developer.networking.wifi-info` ("Access Wi-Fi Information") entitlement, *plus*
one of: precise-location authorization (`NSLocationWhenInUseUsageDescription` +
CoreLocation), an app-configured network via `NEHotspotConfiguration`, an active VPN
config, or an active `NEDNSSettingsManager` config. Without the entitlement it returns
`nil` — silently.

**That entitlement is not available to a free personal Apple ID team.** This project signs
with a free personal team and sideloads (`docs/SETUP.md`); there are currently no
`.entitlements` files in `ios/`. `network_info_plus` documents this directly: the
entitlement is "only possible when using a professional development team and not a
personal one."

**So the SSID/BSSID/securityType path costs $99/yr.** It is not a code problem. This is
the single decision the owner must make before Phase 3 starts (§3).

### 1.3 What needs no entitlement at all

Everything below works today, unsigned, on a free Apple ID:

- **Reachability & interface type** (`connectivity_plus`) — "are you on Wi-Fi vs. cellular."
  Does *not* reveal which network.
- **Device IP / subnet / gateway address** — `network_info_plus` splits cleanly here, and
  the split is exactly what Tier A needs. `getWifiName()`/`getWifiBSSID()` are marked ⚠️ on
  iOS (entitlement-gated), but **`getWifiIP()`, `getWifiSubmask()`, `getWifiBroadcast()`
  and `getWifiGatewayIP()` are ✅ on iOS with no entitlement** — they read the interface,
  not the network identity. Gateway IP is a *location*, not an *identifier*, so Apple
  permits it.
  - Simulator behaviour, **measured 2026-08-02 and contradicting the plugin's own docs**:
    the docs say all Wi-Fi info returns null on the Simulator, but in practice it inherits
    the Mac's network stack and returns the *host's* real IP, subnet and gateway
    (observed: a private `10.x`/`192.168.x` address, its mask, and the LAN gateway —
    i.e. the developer machine's own network, not a stub). The gateway probes do
    run under `flutter drive`. Only SSID/BSSID are genuinely unavailable there.
  - This does **not** remove the need for a device pass: the Simulator assesses the Mac's
    connection, not the phone's. A green drive run proves the code path works, not that
    the phone's network was ever examined. The drive test must therefore assert the flow,
    not any specific finding — the host's network decides the outcome.
  - Do **not** hand-roll this via routing sockets: `<sys/route.h>` is macOS-SDK-only and
    absent from the iOS SDK, and Apple DTS's only "fully supported" suggestion is
    implementing traceroute. Use the plugin's supported path.
- **Port probing the gateway** — plain Dart `Socket.connect` to the gateway address.
  Requires only `NSLocalNetworkUsageDescription`, **already present in `Info.plist`** for
  the local Supabase stack.
- **Captive-portal / hijack detection** — HTTP probe to a known endpoint; a redirect or
  altered body means an intercepting portal.
- **DNS-tampering detection** — resolve a known-good hostname, compare against expected.
- **TLS-interception detection** — an HTTPS handshake failure to a pinned host is a strong
  MITM signal.
Vendor identification via OUI is **not** in this list — it needs a MAC address, and on iOS
neither the gateway MAC (ARP table off-limits) nor the BSSID (entitlement-gated) is
readable. It is Tier B only, and approximate even there (§6).

This is the honest capability floor, and it is enough to build a genuinely useful
security checker — it just isn't a network *scanner*.

### 1.4 Escape hatches evaluated and rejected

Recorded so they don't get re-investigated later:

| Route | Verdict |
|---|---|
| **Wi-Fi Aware** (`com.apple.developer.wifi-aware`, new in iOS 26) | **No.** Despite the promising name, it is peer-to-peer discovery of *other devices* running *your* app (an AirDrop alternative, opened up under the EU DMA). It does not enumerate access points and has no bearing on AP security assessment. |
| **`NEHotspotConfiguration`** as a `fetchCurrent` unlock | **No.** It's a genuine loophole on paper — configuring a network via this API authorises SSID reads *without* CoreLocation. But it needs the Hotspot Configuration capability (still an entitlements file the free personal team can't provision), it always shows a system "Wants to Join Wi-Fi Network" prompt that cannot be suppressed, and `joinOnce` has been unreliable since iOS 15. Absurd UX for a read-only checker: you'd re-join a network to learn its name. |
| **`getifaddrs` / routing sockets** for gateway + MAC | **Partially.** `getifaddrs` works and underpins the plugin's IP methods; routing sockets don't exist on iOS. The gateway *MAC* stays unreadable — the ARP table is off-limits, deliberately neutered years ago as a device-identifier privacy measure. |
| **`wifi_scan` / `wifi_iot` plugins** | **No.** iOS implementations are stubs; adopting them yields an empty list on device. |

---

## 2. Revised scope

> **Assess the network you are on, and keep a history of networks you have assessed —
> rather than survey networks you are not on.**

This preserves the request's real intent (don't trust a network blindly) while being
buildable. Two tiers, gated on the entitlement decision:

| Tier | Needs | Delivers |
|---|---|---|
| **A — Active Probe** | Nothing (free Apple ID) | Device IP/subnet/**gateway IP** (all confirmed entitlement-free), captive portal, DNS tampering, TLS interception, gateway port exposure, verdict + advice, history |
| **B — Network Identity** | `wifi-info` entitlement (paid account) | SSID/BSSID display, `securityType` (open/WEP/personal/enterprise), per-SSID history, BSSID-derived vendor, protocol/vendor dataset matching |

**Tier A is the MVP** — it ships on the current signing setup and is where most of the
user-visible value is. Tier B is a strict additive layer behind a capability check; the
sub-app must degrade cleanly when the entitlement is absent, exactly as `glassSupportedProvider`
gates Liquid Glass.

### User stories

**Tier A (MVP)**
1. I can run a one-tap safety check on the network I'm currently connected to.
2. I get a clear verdict — Safe / Caution / Unsafe — with plain-language reasons, not raw
   packet data.
3. The app warns me if a captive portal is intercepting my traffic.
4. The app warns me if DNS answers look tampered with.
5. The app warns me if TLS to a known-good host fails (possible interception).
6. The app tells me if my gateway exposes admin ports (80/443/23/22) to the LAN.
7. Each check explains *what it means* and *what to do about it*.
8. I can see a history of past checks and how a network's verdict changed over time.

**Tier B (entitlement-gated)**
9. I see the SSID/BSSID of the network being assessed, and its security type.
10. An **open** or **WEP** network is flagged as unsafe before I send anything over it.
11. The app matches the access-point vendor (from the BSSID's OUI) against a local
    vulnerability dataset and tells me about known issues affecting that product family
    (WPS Pixie Dust, default credentials, etc.) — phrased as advisory, never as a verdict
    on my specific router.
12. History is keyed per-SSID so I can see "you've checked this café's Wi-Fi 4 times."

**Explicitly out of scope**
- Listing nearby networks (§1.1 — impossible on iOS).
- Cracking, deauth, packet capture, handshake capture, or any active attack. This is a
  defensive posture tool for networks the user is legitimately on. Probing is limited to
  the user's own gateway and known-good public endpoints.
- Scanning other hosts on the LAN (nmap-style sweeps) — noisy, slow, and on a network the
  user doesn't own it is arguably hostile. Gateway only.

---

## 3. Decision required before implementation

The entitlement question gates roughly half the feature set, so it should be settled
first rather than discovered mid-build:

| Option | Cost | Result |
|---|---|---|
| **A. Ship Tier A only** | Free | Works on current sideload setup. No SSID, no security type, no CVE matching. Recommended starting point. |
| **B. Enroll in Apple Developer Program** | $99/yr | Unlocks Tier B *and* removes the 7-day re-sign routine + TestFlight (already a standing roadmap risk). |
| **C. Add Android** | Free | Android has `getScanResults()` — the *original* full scanning vision is buildable there, but the project is iOS-first/single-user. |

**Recommendation: A now, B when the paid account is justified on its own merits.** The
$99 buys more than this sub-app (it retires the weekly re-sign chore, a known standing
risk), so it shouldn't be evaluated as a Wi-Fi-checker cost alone. Build Tier A behind a
capability flag so Tier B activates without restructuring.

---

## 4. Assessment flow

```
[Wi-Fi Checker home] ──"Run check"──▶ preflight: connected via Wi-Fi? (connectivity_plus)
       │                                        │ no → "Connect to Wi-Fi to run a check"
       │                                        ▼ yes
       │                        ┌───────────────────────────────┐
       │                        │  identity (Tier B, if avail)  │
       │                        │  SSID · BSSID · securityType  │
       │                        └───────────────┬───────────────┘
       │                                        ▼
       │            ┌──── probes run concurrently, each independently timed out ────┐
       │            │  captive portal · DNS integrity · TLS integrity               │
       │            │  gateway reachability · gateway open ports · encryption tier  │
       │            └───────────────────────────┬──────────────────────────────────┘
       │                                        ▼
       │                         findings[] each {severity, title, detail, advice}
       │                                        ▼
       │                    match against local vulnerability dataset (§6)
       │                                        ▼
       │                     verdict = max(severity) → Safe / Caution / Unsafe
       │                                        ▼
       └◀────────────── persisted to wifi_scans + wifi_findings ───────────────────┘
```

Every probe is **independently fallible**: one timing out must degrade that single finding
to `unknown`, never fail the whole assessment. This mirrors the Grocery lesson that a
missed Open Food Facts lookup routes to manual entry rather than an error state.

### Scanning state (`theme/wifi_scanning_animation.dart`)

While probes run, the home screen crossfades to a radar animation: a rotating gradient
sweep with a bright leading edge, two outward pulse rings offset by half a period, a
progress arc on the outer ring, and a checklist that ticks each probe off as it settles.

This is legibility, not decoration. Probes run concurrently and each can hang to its own
5s timeout, so a bare spinner leaves the user unable to distinguish "working" from
"stuck" — naming the check that just finished makes the wait interpretable, and the
progress arc gives it a visible end. `runAll` therefore takes an `onProbeComplete`
callback; it fires in *completion* order (whichever network check returns first), not
list order, so the UI must not assume a sequence.

Two implementation constraints worth preserving:

- **Pure `CustomPainter`, no new assets and no new icon glyphs.** Anything that changes the
  compiled asset catalog would force a full `make ipa` for a styling tweak; painting keeps
  the animation patchable over Shorebird like the rest of the Dart code (CLAUDE.md).
- **A repeating animation never "settles".** Any widget test touching this state must use
  bounded `pump(duration)` calls — `pumpAndSettle` waits for a still frame that, by design,
  never arrives while a check is running, and times out instead. The e2e helper `_waitFor`
  was converted to plain `pump` for exactly this reason.

Navigation to the result is deliberately delayed ~450ms after the last probe so the final
checkmark is seen rather than painted and immediately replaced.

### Probe definitions

| Probe | Method | Unsafe when |
|---|---|---|
| Captive portal | HTTP GET to a known 204-returning endpoint | non-204 / redirect / body present |
| DNS integrity | Resolve known hostnames, compare to expected set | resolves to unexpected/private IP |
| TLS integrity | HTTPS handshake to a pinned known-good host | handshake/cert validation failure |
| Gateway exposure | TCP connect to gateway :80/:443/:22/:23 | 23 (telnet) or 22 open → high severity |
| Encryption tier | `securityType` (Tier B) | `open` → high · `wep` → high · `unknown` → caution |

Severity ladder: `info` < `low` < `medium` < `high` < `critical`. Verdict maps
`high`/`critical` → **Unsafe**, `medium` → **Caution**, else **Safe**.

---

## 5. Data model (migration `0010_wifi.sql`)

Follows the established conventions: `wifi_*` prefix, `user_id uuid default auth.uid()`,
RLS `user_id = auth.uid()` on all operations, and FK indexes (the `0008` lesson).

```sql
-- A single assessment run.
wifi_scans (
  id uuid pk, user_id uuid default auth.uid(),
  ssid text,                    -- null when entitlement absent (Tier A)
  bssid text,                   -- null when entitlement absent
  security_type text,           -- open|wep|personal|enterprise|unknown|null
  verdict text not null,        -- safe|caution|unsafe
  gateway_ip inet,
  vendor text,                  -- BSSID-OUI-derived; always null in Tier A
  created_at timestamptz default now()
)

-- Individual findings belonging to a scan.
wifi_findings (
  id uuid pk, user_id uuid default auth.uid(),
  scan_id uuid references wifi_scans on delete cascade,
  probe text not null,          -- captive_portal|dns|tls|gateway_ports|encryption
  severity text not null,       -- info|low|medium|high|critical
  status text not null,         -- pass|fail|unknown  ← unknown = probe errored/timed out
  title text not null,
  detail text,
  cve_ids text[]                -- matched dataset entries, if any
)
```

`ssid` is nullable by design — Tier A produces rows with a null SSID, and history groups
those as "Unidentified network." Storing findings as rows (not a jsonb blob) keeps
"how did this network's verdict trend" a plain SQL query, the same reasoning that gave
Grocery a `grocery_price_entries` ledger rather than a price column.

**Privacy note:** SSID/BSSID are location-correlating identifiers — a BSSID is effectively
a geolocation. RLS keeps them per-user, and Settings must offer "clear scan history."
Never transmit them anywhere except this user's own Supabase rows.

---

## 6. Local vulnerability dataset

A **bundled, versioned JSON asset** (`assets/wifi/vulns.json`) — no runtime API, so checks
work with no connectivity, which matters since the network under test may be the broken
thing.

```jsonc
{
  "version": "2026-08-01",
  "protocols": [
    { "id": "OPEN-NET",  "match": {"security_type": "open"},
      "severity": "high",
      "title": "Unencrypted network",
      "detail": "Traffic is sent in the clear and can be read by anyone in range.",
      "advice": "Avoid signing in to anything. Use cellular or a VPN." },
    { "id": "CVE-2001-WEP", "match": {"security_type": "wep"},
      "severity": "critical",
      "title": "WEP encryption is broken",
      "detail": "WEP can be cracked in minutes with commodity tools.",
      "advice": "Treat as fully open. Do not use for anything sensitive." }
  ],
  "vendors": [
    { "oui": "XX:XX:XX", "vendor": "…", "issues": [
      { "id": "WPS-PIXIE", "severity": "high",
        "title": "WPS Pixie Dust",
        "detail": "Weak nonce randomisation lets the WPS PIN be recovered offline in seconds.",
        "advice": "Disable WPS in your router's admin settings." } ] }
  ],
  "services": [
    { "port": 23, "severity": "critical", "title": "Telnet exposed on gateway",
      "detail": "Telnet is unencrypted; credentials cross the LAN in plaintext.",
      "advice": "Disable telnet on the router." }
  ]
}
```

Three match dimensions — `security_type`, OUI, open service ports — so Tier A can still
match on `services` alone while `protocols`/`vendors` light up under Tier B.

**On the `vendors` dimension specifically:** the gateway MAC is **not readable on iOS** at
all (the ARP table is deliberately off-limits as a device-identifier privacy measure), so
vendor identification cannot come from the gateway. Under Tier B it can only be derived
from the **BSSID** OUI — which identifies the *access point radio*, and on consumer
all-in-one gateways is usually the same device, but on separate AP/router setups is not.
The `vendors` dimension is therefore Tier B *and* inherently approximate; on Android it
would work from the gateway MAC directly. Weight `vendors` findings as `low`/`medium`
advisory only, never `high`.

**Scope discipline:** this is *not* a CVE mirror. Router CVEs are firmware-version-specific
and we cannot read the firmware version — claiming a specific CVE from an OUI alone would
be a false positive generator. Entries are advisory and phrased as "this vendor family has
had…", never "your router is vulnerable to…".

### Where the data comes from

Two hand-maintained sections and one generated one — the split matters, because they have
very different confidence levels.

| Section | Source | Confidence |
|---|---|---|
| `protocols` | Hand-written protocol facts (WEP broken since 2001, open is unencrypted) | High — these don't change |
| `services` | Hand-written protocol facts (telnet is plaintext, 2323 is the Mirai port) | High — and the only rules that fire on a Tier A build |
| `vendors` | **Generated** by `tools/build_wifi_dataset.py` | Advisory only, capped at `medium` |

`tools/build_wifi_dataset.py` builds the vendor section from two free, keyless feeds:

- **CISA KEV** — vulnerabilities confirmed *actively exploited in the wild*, a far higher
  bar than "a CVE exists". 1,656 entries as of catalogue 2026.07.29, of which 177 are
  router-vendor.
- **IEEE OUI registry** — the authoritative MAC-prefix → organisation mapping (39,885
  assignments; ~2,992 belong to router vendors).

**The generator deliberately does not emit per-CVE rules.** KEV entries are pinned to a
model and firmware ("TP-Link TL-WR841N, httpd on port 80"), while the app only ever learns
an OUI — the vendor's radio prefix, not the model and never the firmware. An OUI→CVE join
would tell every TP-Link owner they have a flaw affecting one model on one firmware range.
What it emits instead is one *aggregate advisory per vendor*: "N actively-exploited
vulnerabilities, most recently <year> — check your model and update firmware." True,
useful, and it asserts nothing about the specific device.

Two thresholds keep it honest: a vendor needs **≥3** KEV entries to earn an advisory (one
CVE is noise; a pattern is signal), and a vendor with no OUI in the registry is skipped
rather than shipped as a rule that could never fire. KEV's own `requiredAction` text is
federal compliance boilerplate ("follow applicable BOD 22-01 guidance") and is **not**
reused as user advice.

**Human review is part of the pipeline, not optional.** Run `--dry-run`, read the summary,
regenerate, read the diff, then upload. "Your router's vendor has a bad track record" is a
claim about a real company and deserves a human read before it ships.

```sh
python3 tools/build_wifi_dataset.py --dry-run   # summary only, writes nothing
python3 tools/build_wifi_dataset.py             # regenerate vendors[]
# review the diff, then upload assets/wifi/vulns.json to the wifi-dataset bucket
```

Regenerating only touches `vendors[]` and `version`; `protocols[]` and `services[]` are
preserved untouched.

**OTA note:** `vulns.json` is a new asset file. Per `CLAUDE.md`, adding it changes the
compiled asset catalog → **first ship requires `make ipa`, not `make patch`.** Subsequent
*edits to the existing file's contents* patch fine. Bundle the asset in the same release
that introduces the sub-app.

### Updating the dataset without shipping a build

That OTA constraint is exactly why the dataset is also fetchable at runtime. A bundled
asset can only change with a release, so without a remote source every new vulnerability
entry would mean a full `make ipa` and a re-sideload. Security data changes on its own
schedule and should not be welded to the app's release cycle.

- **Source**: `wifi-dataset` public Storage bucket, object `vulns.json` (migration 0011).
  Public read is deliberate — the dataset holds no user data and no secrets, only
  already-public advisories, and requiring auth would break the offline-first story for
  no gain. Writes stay restricted to authenticated users.
- **Precedence**: whichever of the cached download and the bundled asset has the **newer
  version** wins. Not "cache always wins" — that was the original implementation and it was
  a bug: a new app release shipping a newer bundled dataset would be shadowed forever by an
  older download, so the user would install an update containing new rules and silently
  keep running the old ones. The bundle remains the floor (a fresh install works with no
  network, which matters because the network under assessment may be the broken thing), but
  it is no longer permanently outranked.
- **Trigger**: manual only — Settings → "Check for updates". No background fetching, so
  the app never spends the user's data unasked.
- **Version gate**: `DatasetUpdater.isNewer`, a lexicographic compare that is correct only
  because versions are zero-padded ISO dates. Anything not matching `YYYY-MM-DD` is
  treated as *not newer*, so a malformed upload cannot downgrade a working dataset. A
  malformed *payload* is likewise rejected before it can replace the local copy.
- **Cache writes** go to a temp file and are renamed into place, so an interrupted write
  cannot leave a truncated cache shadowing the good bundled copy. A corrupt cache falls
  through to the bundle rather than throwing.

To publish an update: bump `version` in the JSON, upload it to the bucket, done — no
release, no patch, no re-sideload.

Verified end-to-end 2026-08-02 against the local stack: uploading a `2026-09-15` dataset
with an added FTP rule, then tapping "Check for updates", reported *"Updated to 2026-09-15
(13 entries)"* and refreshed the version and entry-count rows live, without an app restart.

---

## 7. Module layout

Mirrors `subapps/grocery/`; no shell changes beyond one registry line.

```
lib/subapps/wifi/
  wifi_subapp.dart              # SubApp impl: id 'wifi', StatefulShellRoute
  data/
    wifi_capability.dart        # entitlement/Tier-B probe → capability provider
    wifi_network_info.dart      # NEHotspotNetwork bridge (Tier B), null-safe
    wifi_probe_service.dart     # the six probes, each independently timed out
    vulnerability_dataset.dart  # loads + matches assets/wifi/vulns.json
    wifi_assessment.dart        # verdict/severity model
    wifi_repository.dart        # Supabase reads/writes
  screens/
    wifi_home_screen.dart       # current network + "Run check"
    wifi_result_screen.dart     # verdict + findings list
    wifi_history_screen.dart    # past scans
    wifi_settings_screen.dart   # clear history, dataset version
  theme/wifi_theme.dart         # distinct identity, scoped to /apps/wifi/**
```

Registration is one line in `lib/subapps/registry.dart` — `WifiSubApp()` — which is the
Phase 3 exit criterion ("two sub-apps coexist with zero shell changes beyond registry
registration").

### Conventions to carry over

- **`GlassAppBar` / `GlassSurface`** for every top-level screen — not raw `AppBar`
  (`CLAUDE.md`). No exception is warranted here; there's no full-bleed camera surface like
  the Grocery scanner's.
- **Scoped theme** like `GroceryTheme` — a security tool reads well in a distinct hue
  (slate/blue), scoped to `/apps/wifi/**` so the shell is untouched.
- **`autoDispose` provider invalidation** — the Grocery bug where Catalog/Analytics showed
  stale data until restart came from providers never being invalidated after writes.
  Running a check must invalidate the history provider in the same path that writes it.
- **Permission prompts must honour `SKIP_PERMISSION_PROMPTS`** (`data/e2e_flags.dart`) if
  Tier B's location request lands, so the e2e drive test stays unattended.

---

## 8. Phasing

**8.1 — Tier A MVP (free Apple ID)**
- [ ] Migration `0010_wifi.sql`: `wifi_scans`, `wifi_findings`, RLS, FK indexes
- [ ] Sub-app skeleton + registry line + scoped theme; `GlassAppBar` throughout
- [ ] `network_info_plus` for IP/subnet/gateway (entitlement-free methods only — never
      call `getWifiName`/`getWifiBSSID` in Tier A; they return null and imply a bug)
- [ ] `wifi_probe_service.dart`: captive portal, DNS, TLS, gateway reachability, ports
- [ ] `vulns.json` asset + matcher (`services` dimension) — ship via `make ipa`
- [ ] **Verify gateway probes on the physical iPhone** — the Simulator does exercise this
      path (it inherits the Mac's network), but it assesses the Mac's connection, not the
      phone's, so only a device run proves the real thing
- [ ] Home / Result / History / Settings screens; verdict + advice copy
- [ ] Persist scans + findings; invalidate history provider on write
- [ ] Unit tests for severity→verdict rollup and dataset matching
- [ ] e2e drive test: dashboard → Wi-Fi Checker → run check → result → history. Assert the
      *flow* completes, never a specific finding: probe outcomes depend on the host
      machine's own network, so pinning them would fail the suite on any developer behind
      a proxy — the exact condition the app exists to detect

**8.2 — Tier B (only if the paid account is taken)**
- [ ] Add `wifi-info` entitlement + `NSLocationWhenInUseUsageDescription`
- [ ] `NEHotspotNetwork` platform channel; capability provider gates the UI
- [ ] SSID/BSSID/`securityType` on results; per-SSID history grouping
- [ ] `protocols` + `vendors` dataset dimensions; OUI vendor lookup
- [ ] Verify the Tier A fallback still renders correctly with the entitlement absent

**8.3 — Optional**
- [ ] Android build to unlock true nearby-network scanning (`getScanResults()`) — the
      original vision, buildable only here
- [ ] Scheduled re-check with a local notification on verdict regression

**Exit criterion:** running a check on a known-bad network (open Wi-Fi, or a gateway with
telnet exposed) yields an **Unsafe** verdict with actionable advice; a home network yields
**Safe**; results persist and are visible in Supabase; the shell required no changes beyond
one registry line.

**First real-world result (2026-08-02, simulator against the dev Mac's own network).**
The Tier A path produced a true positive on its first genuine run: the LAN gateway
answered on port 22, giving a `medium`/`SVC-SSH` finding and a **Use Caution** verdict,
alongside a passing captive-portal check. Independently confirmed with `nc -z` — port 22
open, 23 and 80 closed — so the port probe is neither inventing nor missing services. The
scan persisted and rendered in History with the correct stored verdict.

Worth noting what this validates beyond "it runs": the severity ladder behaved as
designed. An open SSH port is a real widening of attack surface but not an emergency, and
it correctly produced Caution rather than Unsafe — the `medium` rung exists precisely so
findings like this do not get inflated into alarm, which is what would erode trust in the
tool fastest.

---

## 9. Honest limitations to surface in-app

Trust in a security tool collapses the moment it overstates itself, so these belong in the
UI, not just this doc:

- It **cannot see networks you aren't connected to** (iOS restriction).
- It **cannot tell WPA2 from WPA3** (Apple API limitation).
- Vendor findings are **advisory by product family**, not a firmware-verified verdict.
- A **Safe** result means "no problems detected by these checks" — not "this network is
  safe." A passive eavesdropper is undetectable from the client side, by definition.

---

## Related docs

- [../ARCHITECTURE.md](../ARCHITECTURE.md) — sub-app contract
- [../DATA_MODEL.md](../DATA_MODEL.md) — schema + RLS conventions
- [../ROADMAP.md](../ROADMAP.md) — Phase 3
- [GROCERY_TRACKER.md](GROCERY_TRACKER.md) — reference sub-app spec
- [../SETUP.md](../SETUP.md) — signing, sideloading, OTA workflow
