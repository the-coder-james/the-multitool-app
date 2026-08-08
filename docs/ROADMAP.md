# Roadmap — The Multi Tool App

Phases per [PLAN.md](PLAN.md). Each phase has an exit criterion so "done" is unambiguous.

## Phase 0 — Research & docs ✅

- [x] Competitor research and free-tier service verification → [RESEARCH.md](RESEARCH.md)
- [x] Architecture + sub-app contract → [ARCHITECTURE.md](ARCHITECTURE.md)
- [x] Schema + RLS draft → [DATA_MODEL.md](DATA_MODEL.md)
- [x] Grocery Tracker spec → [sub-apps/GROCERY_TRACKER.md](sub-apps/GROCERY_TRACKER.md)
- [x] Decisions locked: Flutter · personal-device iOS · single user · Open Food Facts

**Exit**: docs approved by owner.

## Phase 0.5 — Scaffolding & environment ✅

- [x] Install/verify toolchain: Xcode 26.6, CocoaPods 1.16.2, Flutter 3.44.6 (`flutter doctor` clean for iOS)
- [x] `flutter create` the app (`com.themultitool.app`, iOS only); stub `package.json` deleted
- [x] `git init` + first commit; Flutter `.gitignore`; module folders from ARCHITECTURE.md; hello-shell `main.dart` (analyze + test green)
- [x] Hosted Supabase project created (ap-southeast-1); project ref and creds live in gitignored `.env.prod`
- [x] Supabase CLI 2.102.0 + `supabase init`; project linked, `db push` applied 0001
- [x] Shorebird CLI 1.6.113 installed; `shorebird init` done (app registered, `shorebird.yaml` committed)
- [x] App runs on the physical iPhone — Xcode Apple-ID signing blocker bypassed via `make ipa` (unsigned release) + Sideloadly install; confirmed working on-device
- [x] GitHub repo + keep-alive Action (secrets set: `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SHOREBIRD_TOKEN`)

**Exit**: "Hello shell" app launches on the iPhone from a fresh clone with documented steps ([SETUP.md](SETUP.md)). ✅ Done — confirmed on physical iPhone via Sideloadly install.

## Phase 1 — Data modeling & shell app ✅

- [x] Migration 0001: `profiles`, `subapp_settings`, RLS, signup trigger (applied to local stack **and** hosted via `db push`)
- [x] Auth flow: sign up / login / logout / session restore; router redirects
- [x] Dashboard: tile grid rendered from the `SubApp` registry (with a placeholder sub-app)
- [x] Profile screen: display name, app settings (theme), sign-out, app/version info
- [x] Riverpod + go_router wiring per ARCHITECTURE.md; theming baseline
- [x] E2e test drives login → dashboard → placeholder → profile → sign-out on the simulator (`flutter drive`, see SETUP.md)
- [x] First Shorebird release + test patches delivered OTA — releases published unsigned via `make ipa` (Sideloadly signs on install); CI auto-patch Action (`.github/workflows/ota-patch.yml`) confirmed green end-to-end on `macos-26`/Xcode 26.6, delivering the 🐦 placeholder patch and the in-app updater UI (Profile "Check for updates" + Dashboard banners) to the physical device
- [x] On-device pass of the exit flow — confirmed on the physical iPhone via Sideloadly install: login → dashboard → placeholder → profile (theme toggle, display name, sign out) → sign back in

**Exit**: login → dashboard → placeholder sub-app → profile all work on-device; an OTA patch has been applied successfully. ✅ Done — confirmed on physical iPhone.

## Phase 1.5 — Liquid Glass theming (feature request)

Researched 2026-07-23. Apple shipped Liquid Glass with iOS 26 (Sep 2025); Flutter's own
Cupertino widgets have **not** caught up — the official tracking issue
([flutter/flutter#170310](https://github.com/flutter/flutter/issues/170310)) says the plan
is to split Cupertino into a standalone package and rebuild it against the Liquid Glass
spec, but the realistic ship window is **2–3 years out**. Not worth waiting on.

Third-party packages fill the gap today, in two flavors that matter a lot given this app's
Shorebird-OTA-first workflow:
- **`cupertino_liquid_glass`** — pure Dart (`BackdropFilter` + custom painters + spring
  physics), *approximates* the glass look. No native code/platform channel → **patches over
  OTA** like the rest of the app, no version bump or new IPA needed to tweak it.
- **`cupertino_native` / `adaptive_platform_ui`** — renders *real* native iOS 26 UIKit
  components via hybrid composition. More authentic, but it's plugin/native code — same
  bucket as the icon-font/asset-catalog issues already hit: any change requires a new
  release build (`make ipa`), never a patch. `adaptive_platform_ui` does already do the
  exact 3-way fallback this phase wants (Liquid Glass on iOS 26+ / classic Cupertino on
  older iOS / Material on Android), at the cost of being release-locked.

Recommendation: prefer `cupertino_liquid_glass` (or a hand-rolled equivalent) specifically
to keep the fast OTA patch loop intact, reserving a native package only if the pure-Dart
approximation proves visually insufficient.

- [x] Pick approach: `cupertino_liquid_glass` (patchable, pure Dart) — chosen to keep the
      OTA patch loop intact
- [x] `glassSupportedProvider` (`lib/core/theme/glass_support.dart`) — `device_info_plus`
      reads `IosDeviceInfo.systemVersion`; resolves `true` only on physical iOS 26+
- [x] `GlassAppBar` + `GlassSurface` (`lib/core/theme/glass_surface.dart`) — shared wrappers
      every screen uses instead of `AppBar`/hand-rolled containers; documented as the
      required pattern in [CLAUDE.md](../CLAUDE.md) and in the `SubApp` contract doc-comment
      so future sub-apps pick it up by convention, not by copy-paste luck
- [x] Wired into the shell: dashboard, profile, and the placeholder sub-app's `AppBar`s
      replaced with `GlassAppBar`
- [x] iOS version gate + Android/pre-26 fallback — both widgets render the existing flat
      Material look when `glassSupportedProvider` is false; no separate code path for
      sub-app authors to maintain
- [ ] Visual pass on-device: physical iPhone (iOS 26.x, confirm glass renders) — no pre-26
      iOS device available to confirm the fallback path physically, but it's exercised by
      construction (same widget tree, `enabled: false` branch) and covered by the simulator
      verify pass

**Exit**: on iOS 26+ the shell renders with Liquid Glass styling; on Android and pre-iOS-26
devices it falls back cleanly to the existing theme with no visual regressions. Implemented
2026-07-23; pending final on-device confirmation of the glass look on the physical iPhone.

## Phase 2 — Grocery Tracker MVP & robustness

Merged with the former Phase 3 (price history/robustness) — same app, same sub-app, no
reason to split the exit criteria into two phases.

- [x] Migration 0002: `grocery_*` tables + RLS; migration 0003 added `grocery_lists.list_date`
      (user-editable planned shopping date, defaults to today)
- [x] Sub-app registered (replaces the Phase 1 placeholder); lists home — Active (banner,
      max one at a time — blocked with a prompt otherwise) / Upcoming (future `list_date`)
      / History (renamed from Archived) sections, create list (name, store, date via
      device date picker), or duplicate a previous list's items as a restock — wired into
      the shell registry/router
- [x] List detail: check-off, qty/price quick-edit, a running total fixed above the
      list (not scrolling with it), finish trip — e2e-verified on iOS 26.5 simulator via
      `flutter drive`
- [x] Grocery Tracker settings screen: timezone, currency (defaults to PHP ₱, drives
      live formatting of every price/total shown) — reached from the lists-home app bar
- [x] Barcode scanning (`mobile_scanner`) with targeting overlay + torch
      toggle + debounce (first detection wins, then pops); the scanner is the
      sole entry point for adding an item — no separate manual-add button —
      with an "enter details manually" button on the camera screen itself for
      barcode-less items or when scanning isn't practical
- [x] Open Food Facts lookup → confirm sheet (editable name/brand/qty/price,
      prefilled photo) → catalog write-through cache (`off_synced`, keyed by
      barcode, never re-fetched); manual fallback (blank confirm sheet, no
      barcode written) when OFF misses or the user chose manual entry
- [x] Price entries written automatically from priced list items — `updateItem` writes a
      `purchase`-source `grocery_price_entries` row whenever a price is set; confirmed via
      the drive test + direct DB check
- [x] Catalog screen (searchable, name/SKU/image/last-known price) + basic
      product detail (photo, SKU, price history as a plain list) — reached
      from the lists-home app bar; "last-known price" is derived from the
      latest `grocery_price_entries` row per product, not a stored field
      (price legitimately varies by store/time, so no fixed price column
      was added to `grocery_products`)
- [x] Active-list banner moved to a fixed position above the lists-home
      list (not scrolling with it, same treatment as the list-detail total
      bar) and now shows the active trip's running total
- [x] List-detail item tap opens a full edit dialog — name and photo are
      editable alongside quantity/price, not just the per-trip fields
- [x] Product photos via camera or gallery (`image_picker`) → Supabase
      Storage (`grocery-photos` bucket, migration 0004); available from both
      the post-scan confirm sheet (add-time) and the list-detail edit dialog
      (any time after); a picked photo overrides any Open Food Facts image
- [x] Persistent bottom nav bar (Lists / Catalog / Settings) via go_router's
      `StatefulShellRoute.indexedStack`, each tab keeping its own navigation
      stack; Liquid Glass styling via `GlassSurface` (not a stock
      `BottomNavigationBar`), matching `GlassAppBar`'s iOS 26+/fallback split
- [x] Active-list toggle: creating a list no longer auto-activates it —
      lists sit as `planned` (migration 0005) until the user taps "Start" on
      the Upcoming tile; multiple planned lists can coexist, only one active
      at a time (enforced on start, not on create)
- [x] Upcoming-list reminders: set automatically at creation time (trigger =
      the list's own planned date/time, no repeat) via
      `flutter_local_notifications` + `grocery_list_reminders` (migration
      0005); the Upcoming tile's switch toggles it on/off directly, with an
      edit icon opening the full iOS-Reminders-style dialog (custom
      time + optional daily/weekly/monthly/yearly repeat) when shown;
      scoped to the Grocery sub-app, not shell-level
- [x] New-list dialog captures date **and** time (`grocery_lists.list_date`
      widened from `date` to `timestamptz`, migration 0006); every display
      site (banner, planned/history tiles, restock picker) updated to show
      both
- [x] User-managed product categories (`grocery_categories`, migration 0007)
      — replaces the earlier unused free-text `grocery_products.category`
      column; create/rename/delete via Catalog's "Manage categories" screen,
      assign per-product via a picker on Product Detail
- [x] Fixed reminders firing at the wrong wall-clock time (or not at all) for
      any non-UTC user — `GrocerySettings.timezone` was saved but never
      consulted anywhere; `GroceryNotificationService` now resolves the
      configured IANA zone via `tz.getLocation()` instead of a broken
      `tz.local` default, and both the past-due check and actual scheduling
      reinterpret a reminder's raw date/time components against it
- [x] Camera/Notifications permission status rows on the Grocery Settings
      screen (`permission_handler`) — status + tap to request or deep-link
      to iOS Settings, refreshed when the app resumes
- [x] Catalog filters: category, has-photo, manual-vs-scanned (combinable
      with the existing name search)
- [x] Delete a whole list (not just items inside it) — swipe-to-delete with
      confirm on Upcoming/History tiles; `GroceryRepository.deleteList`
      already existed server-side, now wired into the UI
- [x] Analytics tab: total spend, monthly bar chart (`fl_chart`, newly
      added), spend by store, top products by spend — derived from
      purchase-sourced `grocery_price_entries`; store comes via
      `list_item_id → grocery_lists.store` since the price ledger's own
      `store` column is never populated by any insert path
- [x] Full Cupertino-style theming across the Grocery sub-app (dialogs,
      buttons, switches, checkboxes, list rows, dropdowns→action sheets,
      date/time pickers), plus a distinct produce-green visual identity
      (`GroceryTheme`, seed `Color(0xFF2E7D32)`) scoped to `/apps/grocery/**`
      only — shell theme and `GlassAppBar`/`GlassSurface` untouched; scanner
      screen intentionally left out of scope. See "Visual identity &
      Cupertino theming" in GROCERY_TRACKER.md
- [x] Grouped-row spacing redesign: `GroceryListSection` now renders each
      row as its own floating rounded card with a gap to the next
      (Reminders/Files list style) instead of one continuous
      inset-grouped card with hairline dividers (Settings-app style) —
      fixes every screen at once since it's the sole shared wrapper
- [x] "Choose from catalog": the List detail FAB now offers "Scan barcode" /
      "Choose from catalog" — the latter opens a searchable picker over
      every known product and reuses it as-is via the existing confirm
      sheet, instead of requiring a rescan/re-entry for a product already
      in the catalog
- [x] Price is now required when adding or editing a list item (confirm
      sheet, edit-item dialog) — inline validation blocks submit until a
      valid price is entered; never prefilled from the catalog product
      even when name/brand/photo are, since price is per-trip
- [x] `SKIP_PERMISSION_PROMPTS` e2e flag (`data/e2e_flags.dart`) generalized
      from notification-only to every permission-request call site
      (reminders, Settings screen, both `ImagePicker` sites); also fixed
      the root cause of the notification dialog reappearing despite the
      flag — `DarwinInitializationSettings`'s own constructor defaults
      request permission as a side effect of `initialize()`, independent
      of the explicit `requestPermissions()` call the flag previously only
      gated
- [x] Product detail: price history chart (`fl_chart` line chart with a
      Day/Month/Year granularity toggle, plotting the average per bucket) and
      lowest/average/highest stats. The same toggle was added to Analytics'
      spend chart; both share `TimeBucket`/`bucketSeries` (`data/time_bucket.dart`)
      and `TimeBucketToggle`/`BucketedChart` (`theme/grocery_chart.dart`).
- [x] Product detail per-store breakdown + price comparison: last price vs.
      your prior average (signed %), per-store low/avg/high sorted cheapest
      first, and the potential saving against the cheapest store.
      `fetchProductDetail` now joins store through `list_item_id` like
      `fetchAnalyticsPurchases`; entries orphaned by `on delete set null`
      group under "No store set" rather than being dropped
- [x] Market-price comparison via Open Prices (free, keyless), shown **only**
      on a hit. Coverage is why: 281,797 prices worldwide but only 21 in PHP
      (measured 2026-07), so an always-visible section would be an empty state
      almost every time. Currency is filtered server-side and re-checked
      client-side; the row states how stale the freshest observation is
- [x] Barcode lookup widened past food: `OpenFoodFactsClient` now chains Open
      Food Facts → Open Beauty Facts → Open Products Facts (all free, keyless,
      same v2 API), so toiletries and household goods resolve instead of always
      missing. Verified PH coverage is real but partial; misses still route to
      manual entry. No paid API — Go-UPC has no free tier ($74.95/mo minimum)
- [x] Required SKU on manual entry, with a "No barcode" escape for loose
      produce/repacks/palengke goods; catalog search now matches name, SKU or brand
- [x] Add products directly in Catalog (FAB → scan or manual, same confirm
      sheet as a list, minus qty/price)
- [x] 16 default categories seeded per user (migration 0009), backfilled for
      existing users and trigger-seeded for new ones
- [x] Tools tab: tape-style running-total calculator (`3x25` shorthand) and a
      read-only barcode lookup that checks the catalog before the public databases
- [x] List detail app bar shows the list's name over its planned date/time
      (smaller, muted) instead of a constant "List"
- [x] Fixed Catalog/Analytics showing stale (usually empty) data until an app
      restart — `groceryAnalyticsProvider` was never invalidated anywhere and
      `groceryCatalogProvider` only from product detail, while every provider is
      `autoDispose`. All four item-write paths now invalidate together
- [ ] "vs. last time" comparison at price-entry time; shelf-check entries
- [ ] Trip-total comparison between trips at the same store
- [ ] Decide + implement offline posture (likely `drift` local cache for catalog & active list)
- [ ] Monthly `pg_dump` backup Action (free tier has no backups)
- [ ] Polish: empty states, error handling, haptics, dark mode

**Exit**: complete a real grocery trip end-to-end using the app (scan, price, check off, finish),
data visible in Supabase; after ≥2 real trips, the app answers "am I paying more than last time?"
for any repeat product.

## Phase 3 — Second sub-app & platform maturity

Second sub-app chosen: **Wi-Fi Security Checker** → [sub-apps/WIFI_SECURITY_CHECKER.md](sub-apps/WIFI_SECURITY_CHECKER.md)
(spec written 2026-08-01).

Scoping research turned up a hard platform constraint worth reading before any work
starts: **iOS exposes no public API to list nearby Wi-Fi networks.** The only API that
sees a scan list (`NEHotspotHelper`) needs a managed entitlement Apple grants solely for
hotspot-provider integration, and explicitly refuses for network inspection;
`wifi_scan` ships an iOS *stub*, so adopting it would return an empty list on device.
The sub-app was therefore rescoped from "survey networks around you" to "assess the
network you're on" — same intent, actually buildable.

A second constraint splits the work in two: reading SSID/BSSID/`securityType` via
`NEHotspotNetwork.fetchCurrent()` needs the `com.apple.developer.networking.wifi-info`
entitlement, **unavailable to the free personal Apple ID team this project signs with**.
Hence Tier A / Tier B below.

- [ ] **Decision still open**: stay Tier A only (free), or take the $99/yr paid account to
      unlock Tier B. The $99 also retires the 7-day re-sign chore (a standing risk), so
      it shouldn't be judged as a Wi-Fi-checker cost alone. Tier A shipped first on the
      recommendation, and nothing about it needs undoing if Tier B is taken later
- [x] Tier A (no entitlement) — built 2026-08-02 on `feat/wifi-security-checker`:
      migration 0010 (`wifi_scans`, `wifi_findings`, RLS, FK indexes), probe service
      (captive portal, DNS tampering, TLS interception, gateway port exposure), bundled
      `assets/wifi/vulns.json`, verdict + advice UI, history, scoped slate-blue theme.
      Follow-up research confirmed Tier A is richer than first thought:
      `network_info_plus`'s `getWifiIP`/`getWifiSubmask`/`getWifiGatewayIP` are ✅ on iOS
      **without** the entitlement (only SSID/BSSID are gated), so gateway probing is free.
      SSID reads are never called rather than left to silently return null.
      Verified: `flutter analyze` clean, 145 unit tests pass (36 new), iOS simulator build
      succeeds, migration applies to a fresh local stack with RLS enforced, cascade delete
      and CHECK constraints confirmed by direct DB probing
- [ ] **Verify gateway probes on the physical iPhone** — measured 2026-08-02: contrary to
      `network_info_plus`'s docs, the Simulator does *not* return null for Wi-Fi info; it
      inherits the Mac's stack and reports the host's real IP/subnet/gateway, so the
      gateway path does get exercised under `flutter drive`. But it assesses the Mac's
      connection, not the phone's — only a device run proves the real thing
- [ ] Tier B (entitlement-gated, additive): SSID/BSSID/security type, per-SSID history,
      OUI vendor + vendor/protocol dataset matching; must degrade cleanly when absent
- [ ] Note: `vulns.json` is a **new asset** → first ship needs `make ipa`, not `make patch`
- [ ] Extract any friction found while adding sub-app #2 back into the `SubApp` contract
- [ ] Receipt-OCR bulk import spike (backlog promotion candidate)
- [ ] Optional: Android build — now more than a free bonus, it's the **only** platform
      where the Wi-Fi Checker's original "list nearby networks" vision is buildable
      (`WifiManager.getScanResults()` has no iOS equivalent); also AltStore/Sideloadly
      auto re-sign, or reassess $99/yr TestFlight
- [ ] Optional: Sign in with Apple (requires paid dev account)

**Exit**: two sub-apps coexist with zero shell changes beyond registry registration.

## Phase 4 — Offline-first migration (2026-08-08)

Moved the app off Supabase-as-backing-store onto an on-device SQLite database,
so every feature works with no account and no connection. Supabase stays for
optional sync. See `docs/ARCHITECTURE.md`'s "Offline-first" section for the
decisions and their consequences.

- [x] Drift/SQLite schema mirroring the 10 Postgres tables (`lib/core/db/`)
- [x] All three repositories rewritten against the local store, public method
      signatures unchanged so screens and the existing suite were untouched
- [x] Login gate removed — the app opens on the dashboard; `Supabase.initialize`
      can fail without blocking launch
- [x] Product photos stored locally instead of Storage + expiring signed URLs
- [x] Explicit backup/restore (`lib/core/sync/sync_service.dart`)
- [x] e2e flows rewritten to run with no backend and no test user

The e2e suite turned out to be broken independently of this migration, and was
repaired alongside it:

- `make e2e` never passed `SKIP_PERMISSION_PROMPTS`, which the repo's own
  `e2e_flags.dart` documents as mandatory — so the target could not have passed
  unattended. The target now sets it and pre-grants camera/photos.
- `scanner_screen.dart` ignored that flag entirely and always mounted a live
  `MobileScanner`, so iOS raised a camera prompt on every run. It now renders a
  plain black box under the flag; only the viewfinder is skipped.
- A finder was pinned to `'Enter details manually'`, a label that no longer
  exists (it reads `'No barcode — enter details manually'`).
- The confirm sheet's SKU validation was never satisfied, so "Add to list" was
  silently rejected and the sheet stayed open over every later step.

Debugging note for next time: `binding.takeScreenshot()` under `flutter drive`
captures the **launch image**, not the widget tree, and a simulator screenshot
taken after the run shows stale state. Dump the on-screen `Text` widgets from
the tree instead — that found the real cause in one run after several wrong
turns chasing finders.

Two bugs this surfaced, both fixed and covered by tests:

- **Catalog showed a superseded "last known price".** SQLite timestamps have
  second resolution, so a `MAX(observed_at)` GROUP BY returned an arbitrary row
  among same-second writes. Now ordered with an explicit `rowId` tiebreak.
- **Unhandled exception on every offline launch.** A persisted session makes
  gotrue refresh its token from a background timer, which throws *after*
  `Supabase.initialize` returned — so no try/catch at startup could see it.
  Now caught in a guarded zone, narrowly, so real crashes stay loud.

**Not done, deliberately:** two-way sync with conflict resolution. The schema
carries no per-row change tracking, so a merge would have to guess which side
wins and would silently drop edits. Adding updated-at clocks or a tombstone log
is the prerequisite, and it is a phase of its own.

⚠️ **Migration caveats for an existing install.** This ships as a fresh local
database, so a device that was using the Supabase-backed build starts empty:

- **Existing rows are not imported.** There is no read-from-server path any more,
  so previously synced data has to come back via *Restore* (sign in → Profile →
  Restore), which pulls the last backup. A device upgrading straight from the old
  build has no backup yet — take one from the old build first, or accept the
  reset.
- **Product photos hosted in Supabase Storage will not render.** `image_url` now
  holds a local `file://` path; the old rows hold expiring signed URLs. Those
  photos need re-taking. Catalog text data is unaffected.

**Exit**: the app launches, completes a full grocery trip, and runs a Wi-Fi scan
against a closed backend port, with no unhandled exceptions.

## Standing risks

| Risk | Mitigation |
|---|---|
| Supabase 7-day pause | Weekly keep-alive Action (Phase 0.5); **no longer user-facing** — a paused project costs sync, not access to data |
| No free-tier backups | Monthly `pg_dump` Action (Phase 3); the device now holds the primary copy |
| 7-day free-Apple-ID expiry | Weekly re-sign routine; Shorebird OTA minimizes rebuild need; AltStore or paid account as escape hatches |
| OFF coverage gaps | Manual entry is a first-class path, not an error state |
| Device loss = data loss, now that the device is the source of truth | Backup is explicit and manual by design; prompt for it, and treat "restore on a fresh install" as a flow that must keep working |
| Backup/restore has no merge | Restore is destructive and confirmed in the UI; don't add background auto-sync before per-row change tracking exists |
| **Backup is not atomic server-side** — clear and re-insert are separate REST calls, so a drop between them leaves the *backup* incomplete | Local data is never at risk (it is the source of truth); re-running a successful backup repairs it. Fix properly with a Postgres function called via RPC before treating this as a sole backup |
