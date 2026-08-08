# Sub-App Spec — Grocery Tracker

First sub-app. Personal grocery lists with barcode-based item entry and a private price ledger that compares what you pay now vs. before. Schema in [../DATA_MODEL.md](../DATA_MODEL.md).

## User stories (MVP → later)

**MVP (Phase 2)**
1. I can create a shopping list and add items to it.
2. I can add an item by scanning its barcode; the app fills in name/brand/photo from Open Food Facts, or lets me type them if not found.
3. I can set quantity and the price I paid; checking items off works one-handed in the store.
4. Items I've added before are remembered — scanning a known barcode reuses my catalog entry.
5. When I finish a trip, the list is archived with its date, store, and total.

**Price history (Phase 2)**
6. On a product page I see every price I've recorded, with min/max/average and a trend chart.
7. When I scan a product and enter a price, the app tells me how it compares to what I paid last time ("+$0.50 vs. last time at this store").
8. I can log a shelf price without buying (source = `shelf_check`).
9. I can compare a completed trip's total against my previous trip at the same store.

**Planning & reminders**
10. Creating a list never auto-activates it — it sits as **planned** until I explicitly tap "Start shopping"; only one list may be active at a time.
11. I can attach a custom reminder (date, time, optional repeat) to a planned list, iOS-Reminders-style, and get a local notification when it fires.
12. When creating a list I pick both a date and a time, not just a day.

**Catalog organization**
13. I can create my own categories and assign products to them.
14. I can filter the catalog by category, whether it has a photo, and manual vs. scanned entry.

**Backlog (unscheduled)**
- Receipt OCR to bulk-import a trip (GroceryTrack-style).
- Price-drop awareness, pantry/expiry tracking, shared lists (needs multi-user).

## Core flow: scan / catalog → confirm → priced item

```
[List screen] ──FAB──▶ "Scan barcode" / "Enter manually" / "Choose from catalog"
      │
      ├─ Scan barcode ──▶ [mobile_scanner w/ targeting box, debounced]
      │                        │                   │                    │
      │                   scanned code      "Enter barcode"     "No barcode —
      │                        │             (typed digits)    enter details manually"
      │                        └──────┬──────────┘                      │
      │                               │  (indistinguishable)            │
      ├─ Enter manually ──▶ barcode prompt ──┘                          │
      │                               │                                 │
      │                    ┌──────────▼───────────┐                     │
      │                    │  resolveBarcode()    │                     │
      │                    └──────────┬───────────┘                     │
      │              known in grocery_products? ──yes──▶ prefilled confirm sheet
      │                        │ no                                     │
      │      Open Food Facts family lookup (async, ~1s/db)              │
      │                 found? ──yes──▶ confirm sheet (name/brand/image  │
      │                        │        prefilled; image kept as a link) │
      │                        └─no──▶ blank confirm sheet (barcode      │
      │                                 pre-attached for next time)      │
      │                                                                 │
      │                                            blank confirm sheet (no barcode)
      │
      └─ Choose from catalog ──▶ searchable picker over every known product
                                       │ pick one
                                 confirm sheet, prefilled (name/brand/image),
                                 price left blank — always re-entered per trip
                                       │
                                       ▼
      └◀── item added (qty defaults to 1, price required, editable at checkout)
```

The FAB is the single entry point for adding an item. "Enter manually" opens
the barcode prompt rather than a blank form — the digits are the cheapest
thing to type and unlock the whole lookup. Truly barcode-less items go
through the scanner's secondary "No barcode" button. "Choose from catalog"
reuses an already-known product as-is — same confirm sheet as the scan path,
since prefill logic is keyed off `existingProduct`, not off how the product
was found.

### Resolution order (scanned *or* typed barcode)

Every add path converges on `GroceryRepository.resolveBarcode`, which is the
single implementation of:

```
barcode ──▶ your catalog ──hit──▶ use it (your own edits + photo win)
              │ miss
              ▼
        OFF family lookup ──hit──▶ prefill name/brand/image, attach barcode
              │ miss (or throttled)
              ▼
        blank confirm sheet, barcode attached → next scan is a catalog hit
```

Order matters. The catalog is checked first because it is authoritative: it
carries the user's own name edits and uploaded photo, and hitting the network
for a product already known would be slower *and* risk overwriting those with
generic OFF data. A throttled lookup folds into the miss branch
(`BarcodeResolution.rateLimited` records which), so a burst of scans degrades
to manual entry rather than failing.

**The prompt owns its lookup.** `GroceryBarcodePromptSheet` runs `onSearch`
itself and stays open with a spinner while it runs, rather than popping first
and leaving the user on a blank screen for the ~1s a three-database miss
takes. It closes only when there is something to show, and disables Search
mid-flight so a double-tap can't fire two requests.

On a miss it keeps what was typed, shows an inline message, relabels the
confirm action **"Search again"**, and grows a separate **"Add manually"**
button. Proceeding without a match is therefore always a deliberate press:
`Cancel` means *do nothing*, never a back door into the manual-entry form.
The outcome is a sealed `BarcodePromptOutcome` — `BarcodePromptFound` or
`BarcodePromptAddManually` (which carries the typed barcode, so the new
product still gets it and the next scan is a catalog hit) — or null for
cancel. A *failed* lookup deliberately does **not** offer Add manually: the
product may well exist and the network simply broke, so retry is the right
prompt.

**A typed barcode is not a lesser path.** The scanner's primary fallback is
"Enter barcode" — a damaged or glare-hit label is common and the digits are
usually printed right below the bars. It pops `ScanResultBarcode` exactly like
a scan, so callers cannot tell the two apart and both get the full lookup. The
same prompt is what "Enter manually" opens from the add sheet: typing ~13
digits is far less work than typing name, brand, and photo. Only the
scanner's secondary "No barcode — enter details manually" button skips
lookup, for items that genuinely have none (loose produce, repacks).

OFF images are stored as **hotlinks** (`grocery_products.image_url`), not
re-uploaded — the URLs are stable and CC-BY-SA, and a user-taken photo
overwrites the field later via `uploadProductImage`.

#### The leading-zero trap (`data/barcode.dart`)

A UPC-A code and the EAN-13 for the *same* product differ only by a leading
zero: `028400017459` and `0028400017459` are one tin of chips. Which form a
scan yields is not stable — `mobile_scanner` changed behaviour between 6.x
and 7.x ([issue #1653](https://github.com/juliansteenbakker/mobile_scanner/issues/1653)),
reporting UPC-A as EAN-13 with the zero prefixed — and a user typing the
digits printed under the bars enters the 12-digit form.

That splits data, because the catalog matches barcodes as **exact strings**
(`.eq('barcode', ...)`, plus `unique (user_id, barcode)`): the same product
scanned before and after an upgrade, or scanned once and typed once, becomes
two rows with divided price history. The public API happens to normalise
server-side (verified: the 11-, 12-, and 13-digit forms all resolve), so only
our own database is exposed.

`normalizeBarcode` canonicalises to **GTIN-13** (zero-pad to 13) at every
boundary a barcode enters: scan, typed prompt, confirm-sheet SKU field,
catalog search, and Tools lookup. GTIN-13 rather than zero-stripping because
it is the superset format and keeps short codes distinguishable. EAN-8 is
deliberately left intact — padding it would claim a GTIN-13 belonging to a
different product — and non-numeric payloads (QR, Code-128, URLs) pass
through untouched. `findProductByBarcode` also falls back to the raw string,
so rows written before normalisation existed are still found.

### Barcode lookup: three databases, not one

`OpenFoodFactsClient` chains the whole Open Food Facts family, in order:
Open Food Facts → Open Beauty Facts → Open Products Facts. All three expose
an identical v2 API on different hosts, and all are free, keyless, and
unauthenticated. OFF proper is food-only, so a grocery run full of shampoo,
detergent, and toothpaste missed every time; the two siblings cover exactly
those categories at no extra cost.

Philippine coverage is real but partial — verified live: Jack 'n Jill Chippy
(`4800016641503`) resolves and is tagged `en:philippines`, while several
other local SKUs miss. Nothing in the client is PH-specific (the databases
are global); a miss is simply a normal outcome for local goods, which is why
manual entry stays a first-class path rather than an error case.

These databases are world-editable, so a row can exist with every useful
field blank. A hit whose name, brand **and** image are all empty is treated
as a miss and the chain continues; an image-only hit is kept, since the photo
is still worth prefilling. Per-request timeout is 6s, and a network failure
in one database never aborts the others.

No paid barcode API is used: Go-UPC has no free tier ($74.95/mo minimum) and
Barcode Spider / EAN-Search are trial-only — not justifiable for a
single-user app when the free chain covers the common cases.

**Credentials: none.** All three databases are free for read access and need
no API key, account, or signup. Reads require only a custom `User-Agent`
identifying the app plus a contact address (both sent). Only *write*
operations — editing products, uploading images — would need an OFF account,
and this app never writes to them. Data is ODbL-licensed; product images are
CC-BY-SA.

**Rate limits are real and per-host.** OFF documents 15 product reads per
minute per IP (measured: 429s begin around the 12th rapid request) and
answers with an nginx HTML body, not JSON. The limit is per-host — the
sibling databases still answered while OFF was throttling — but a client that
treated 429 as "not found" would send the user to manual entry for a product
the database actually knows. `OpenFoodFactsClient` therefore throws
`OffRateLimited` on 429/503 and stops chaining, instead of degrading it into
a miss. Callers handle it deliberately: Tools shows "wait a minute and try
again", while the scan paths fall back to manual entry rather than failing
the add. OFF also asks for a 1:1 ratio between API calls and real user scans,
which a scan-driven app satisfies naturally.

Rules:
- Every OFF hit is saved into `grocery_products` immediately → our own permanent cache; never re-fetch a known barcode.
- **SKU is required** on manual entry, with a "No barcode" toggle as the only way past it — plenty of real grocery items (loose produce, repacks, palengke goods) have no barcode to enter. The confirm sheet prefers the SKU the user confirmed over the raw scan, so a misread barcode can be corrected in place.
- Price is **required** on the confirm sheet and the list-detail edit dialog — submit is blocked (inline "Price is required" error) until a valid number is entered. It's never prefilled from the catalog product even when everything else is (name/brand/photo), since price is a per-trip value, not a fixed catalog field — it can still be freely edited every time.
- Setting/updating a price on a list item writes a `grocery_price_entries` row (source `purchase`).
- Adding the same product twice (e.g. once scanned, once via catalog) creates two independent `grocery_list_items` rows — not merged or deduped; each has its own quantity/price.
- Scanner pauses after first successful detection; resume button to scan the next item.

## Planned vs. active lists

`grocery_lists.status` is `'planned' | 'active' | 'done'` (migration 0005).
Creating a list always inserts `'planned'` (the column default) regardless of
`list_date` — there's no more date-based inference of "active." The user
explicitly starts a trip via the "Start" button on a planned list's tile
(`GroceryRepository.startShopping`), which the UI blocks if another list is
already active (same one-active-at-a-time rule as before, just enforced at a
different point: on start, not on create). `GroceryRepository.stopShopping`
reverts a list back to planned without finishing it (not yet exposed in the
UI — no screen calls it today, but the repository method exists for a future
"pause trip" action).

## Reminders

Every list gets a reminder automatically at creation time (`GroceryRepository
.createList`) — trigger time = the list's own planned date/time, no repeat.
This applies to restocks too, since `duplicateList` creates through the same
`createList`. The Upcoming tile's `Switch` reflects whether that reminder
still exists and toggles it on/off directly (no dialog); a pencil icon next
to the switch (shown only when a reminder exists) opens `ReminderDialog` to
customize the time or add a repeat rule (`daily`/`weekly`/`monthly`/`yearly`),
replacing the auto-set reminder with the custom one.

Each reminder (`grocery_list_reminders`, migration 0005) is backed by a
real local notification (`flutter_local_notifications` +
`GroceryNotificationService`, self-contained to this sub-app — not wired
into shell-level `main.dart`, since no other sub-app needs notifications
yet); the DB row is the durable record (`notification_id` + `trigger_at` +
`repeat`) so reminders survive app restarts. Permission is requested lazily,
the first time the user sets a reminder, not at app launch.

### Timezone correctness (bug fixed after initial ship)

Reminders initially fired at the wrong wall-clock time (or silently never,
depending on the user's UTC offset) for anyone outside UTC. Root cause: the
date/time pickers build a naive `DateTime` (no timezone tag) representing
the user's intended wall-clock time; that round-trips through
`grocery_lists.list_date`/`grocery_list_reminders.trigger_at`
(`timestamptz` columns) via a timezone-less ISO string, which
Postgres/PostgREST normalize to a UTC instant — mislabeling the same
clock-face numbers as UTC on read-back. Meanwhile
`GroceryNotificationService` independently defaulted to UTC when resolving
`tz.local` (a no-op: `tz.setLocalLocation(tz.local)` sets the local zone to
itself, since `tz.local` hadn't been set yet).

Fix: `GrocerySettings.timezone` (the Settings screen dropdown — previously
saved but never actually consulted anywhere) is now the single source of
truth. `addReminder`/`GroceryNotificationService.schedule` reinterpret a
reminder's raw year/month/day/hour/minute components against that
configured IANA zone (`tz.getLocation(name)`), both when checking whether a
trigger time is still in the future and when actually scheduling — never
trusting the UTC tag `DateTime.parse` attaches after the round-trip, and
never relying on the device's ambient timezone.

## Permission status (Settings screen)

Camera and Notifications each get a status row (`_PermissionTile`,
`permission_handler` package) showing Allowed/Not allowed/Denied — open
Settings, refreshed on `AppLifecycleState.resumed` so returning from the iOS
Settings app updates the row without a manual refresh. iOS never re-prompts
its own system dialog after the user has explicitly answered Allow/Don't
Allow once, so tapping a "Not allowed" row only re-requests if the OS truly
hasn't asked yet (`PermissionStatus.denied`, pre-first-prompt); once the user
has definitively declined (`permanentlyDenied`), tapping instead opens the
app's page in the iOS Settings app (`openAppSettings()`), since that's the
only place the user can change it at that point.

## Categories

`grocery_categories` (migration 0007) is a user-managed, named list — created,
renamed, and deleted from "Manage categories" (`ManageCategoriesScreen`,
reached via a tag icon on Catalog's app bar; route
`/apps/grocery/catalog/categories`). A product's `category_id` FK is nullable
(`on delete set null`), so deleting a category never deletes its products —
they just become uncategorized. Assignment happens on Product Detail via a
dropdown (`_CategoryPicker`); this replaces the earlier unused free-text
`grocery_products.category` column, which was dropped in the same migration.

**Defaults (migration 0009).** A brand-new account starts with 16 seeded
categories rather than an empty picker (Produce, Meat & Poultry, Seafood,
Dairy & Eggs, Bakery, Pantry & Canned, Rice & Grains, Noodles & Pasta,
Snacks, Beverages, Frozen, Condiments & Sauces, Household, Personal Care,
Baby, Pet) — PH-supermarket oriented but generic enough elsewhere, and all
freely renamable/deletable.

Because categories are per-user rows, "defaults" can't be one shared table;
0009 does it in two halves, mirroring 0001's signup-trigger pattern: a
backfill loop for existing users, plus an extension of `handle_new_user()`
for future signups. The seeding function **no-ops for any user who already
has at least one category**. Without that guard, re-running the migration
resurrects categories the user deliberately deleted and re-adds originals
they renamed (a rename reads as a delete + insert to the unique constraint)
— verified locally as 14 rows becoming 17.

## Catalog filters and search

Catalog's search box matches **name, SKU, or brand** — typing or scanning a
barcode finds the product as directly as typing its name. Alongside it are
three combinable filters: **category** (dropdown, "All categories" default),
**has photo** (chip), and **manual vs. scanned** (choice chips — manual = no
barcode, scanned = has one). All are client-side over the already-fetched
catalog list, no separate query per filter.

## Price comparison (Product detail)

Two independent answers to "am I overpaying?", in priority order.

**Your own ledger** (`data/price_comparison.dart`) is primary, because it has
complete coverage of the products you actually buy:

- **Last price vs. your prior average** — signed percentage, red above /
  green below. Null on a first purchase (nothing to compare) and on a zero
  prior average (a free/promo item), where a percentage would be meaningless
  rather than infinite.
- **Per-store breakdown** — cheapest average first, with count and low/high.
  Requires ≥2 stores; "cheapest" across one store is vacuous.
- **Potential saving** — the gap between the latest price and the cheapest
  store's average, shown only when positive.

`grocery_price_entries` carries no `store` column (0008 dropped it), so
`fetchProductDetail` now joins out through `list_item_id` the same way
`fetchAnalyticsPurchases` does. An entry whose list item was deleted keeps its
price but loses the store (`on delete set null`) and lands in a "No store set"
bucket rather than being dropped.

**Market prices** (`data/open_prices_client.dart`) are strictly a bonus.
[Open Prices](https://prices.openfoodfacts.org) is the OFF family's
crowd-sourced price database — free, keyless, read-only here.

The coverage numbers decide the design. Measured 2026-07: **281,797 prices
worldwide, but only 21 in PHP**, across 13 stores, spanning two years. Most
Philippine grocery barcodes return nothing. So the market section renders
*only on a hit* — no "no market data" row, since that would be the norm rather
than the exception. Loading and error states also collapse to nothing: a
third-party outage must never put an error on a screen whose own data loaded
fine, which is also why `lookup` returns null instead of throwing.

Currency is filtered server-side **and** re-checked client-side; comparing a
₱ purchase against € prices would be worse than showing nothing. Because
crowd-sourced prices go stale, the row states the age of the freshest
observation ("latest 8 month(s) ago") rather than implying it is current.

## Chart bucketing (Analytics + Product detail)

Both charts share `TimeBucket` / `bucketSeries` (`data/time_bucket.dart`) and
the `TimeBucketToggle` / `BucketedChart` widgets (`theme/grocery_chart.dart`).

The Day/Month/Year toggle changes **grouping granularity, not the visible
window** — every data point is always included, just grouped more or less
coarsely, so picking "Year" on a six-month history yields one bucket rather
than an empty chart. Analytics sums each bucket (spend accumulates); product
price history averages it (repeat observations of one product's price should
trend, not stack). A single-point series renders as a headline figure instead
of a chart, since fl_chart can't derive an axis interval from one value.

## Deleting a list

Swiping a tile in **Upcoming** or **History** (`Dismissible`, same
swipe-to-delete pattern as list items) prompts a confirm dialog first — this
cascades to the list's items and price history (FK `on delete cascade`), so
it's not undoable, unlike checking/unchecking an item. `GroceryRepository
.deleteList` already existed server-side; this wires it into the UI. The
active list has no delete affordance (finish the trip first).

## Analytics

Nav bar's **Analytics** tab (`AnalyticsScreen`) shows spending trends derived
from `grocery_price_entries`, scoped to `source = 'purchase'` rows only
(shelf-checks aren't real spend): total spend, a monthly bar chart
(`fl_chart`), a per-store breakdown, and top products by total spend.
`GroceryRepository.fetchAnalyticsPurchases` flattens each purchase with its
product name and the store it was bought at — store comes from
`grocery_lists.store` via `list_item_id`, since `grocery_price_entries.store`
is a column that exists but is **never actually written** by any insert path
in this codebase. `GroceryAnalytics` (in `grocery_analytics.dart`) computes
the three views as pure functions over the already-fetched purchase list, no
extra queries per view.

## Visual identity & Cupertino theming

The Grocery Tracker has its own visual identity, scoped only to
`/apps/grocery/**` — the shell (dashboard, profile) and any future sub-app
keep the shell's teal `ThemeData` (`lib/core/theme/app_theme.dart`)
untouched. `GroceryNavShell` (every route renders through its
`navigationShell` slot) injects `Theme` + `CupertinoTheme` built from a
single produce-green seed color (`GroceryTheme`, `theme/grocery_theme.dart`,
`Color(0xFF2E7D32)`) — this is why `Theme.of(context).colorScheme.*` calls
scattered across every screen (and `fl_chart`'s Analytics bar color) picked
up the green accent without editing each call site. Brightness is derived
from the same `themeModeProvider` the Profile screen's light/dark toggle
already drives, not a second Cupertino brightness state, so both stay in
lockstep.

Beyond the accent color, every Grocery screen (except the scanner, whose
full-screen black camera chrome is intentionally out of scope) is restyled
with Cupertino-style widgets instead of stock Material — dialogs, buttons,
switches, checkboxes, list rows, dropdowns, and pickers. `theme/
grocery_widgets.dart` holds the shared convenience widgets every screen uses
(the same wrapping precedent `GlassAppBar`/`GlassSurface` already set):
`GroceryListSection`/`GroceryListRow`/`GroceryCard`, `GroceryTextField`
(`CupertinoTextField` with a label above it, since Cupertino has no
floating-label decoration), `GroceryButton`/`.tonal`/`GroceryIconButton`
(`CupertinoButton` variants), `GroceryActionSheetPicker` (uniform
replacement for `DropdownButton`/`DropdownButtonFormField` — category
filter, category picker, timezone, currency, repeat-rule),
`GroceryImageSourceSheet` (Take Photo / Choose from Library),
`GroceryDatePickerSheet` (`CupertinoDatePicker` in `.date`/`.time` mode,
kept as two separate pickers, not a combined wheel),
`GroceryCatalogPickerSheet` (searchable full-screen picker over an
already-fetched list — backs "choose from catalog"), and
`GroceryAddItemSourceSheet` (the FAB's "Scan barcode" / "Enter manually" /
"Choose from catalog" action sheet — the catalog option is opt-in via
`includeCatalogPicker`, since on the Catalog screen itself it would be
circular), and `GroceryBarcodePromptSheet` (the type-a-barcode dialog shared
by "Enter manually" and the scanner's "Enter barcode" fallback).

**Row spacing**: `GroceryListSection` renders each of its `children` as its
own independently-rounded floating card (`GroceryCard`,
`secondarySystemGroupedBackground`, 10px radius) with an 8px gap to the
next — Apple's Reminders/Files list style — rather than
`CupertinoListSection.insetGrouped`'s one-continuous-card-with-hairline-
dividers look (the Settings-app style). The latter was the original
implementation and reads as visibly cramped once adjacent rows carry any
real content, which is what every screen in this sub-app does; switching
the shared wrapper fixed every screen at once with no call-site changes,
since `GroceryListSection` is the sole way any screen renders grouped rows.
A `Dismissible` wrapping a row (swipe-to-delete on list items and list
tiles) sits as `GroceryCard`'s child, so its red delete-reveal background
clips to the same rounded corners as the card itself.

A few things intentionally stayed Material: `Scaffold`, `GlassAppBar`,
`GlassSurface`, `BackButton`, `Dismissible` (no Cupertino swipe-to-delete
exists, though the gesture itself already reads as native),
`ScaffoldMessenger`/`SnackBar` (not worth a bespoke overlay for two call
sites), and `FloatingActionButton` (new list on Lists home, add-item on
List detail, new category on Manage categories) — an earlier pass relocated
these into `GlassAppBar` actions since there's no Cupertino FAB equivalent,
but the FAB placement was restored per user preference; the icons
themselves stay `CupertinoIcons.*`. The List detail FAB now opens a source
picker (scan / choose from catalog) rather than jumping straight to the
scanner — see "Core flow" above. The Catalog screen's Manual/Scanned filter
is a `CupertinoSlidingSegmentedControl` with three explicit segments (Any /
Manual / Scanned) rather than two deselectable chips, so "show all" is an
explicit state, not an implicit one.

`GroceryTextField`'s underlying `CupertinoTextField` carries a
`Key('grocery_text_field_$label')` (not just the label `Text`, which sits
as a sibling, not a descendant) — `integration_test/shell_flow_test.dart`
targets those via `find.byKey` instead of `find.widgetWithText(TextField,
...)`, which stopped matching once fields moved off stock `TextField`.

### Verification notes (bugs found and fixed during the e2e pass)

- `ConfirmItemSheet`'s content was a plain (non-scrolling) `Column`;
  `GroceryTextField`'s separate label `Text` (vs. stock `TextField`'s
  built-in floating label) made each field taller, tipping the sheet's
  already-tall content (image + 4 fields + buttons) into a real
  `RenderFlex` overflow on smaller/shorter simulators. Fixed by wrapping
  the content in a `SingleChildScrollView`.
- `_NewListDialog` and `ReminderDialog` originally used `GroceryListRow`
  (`CupertinoListTile`) for their Date/Time/Repeat rows — sized for
  standalone list sections, not compact dialog content, and overflowed
  `CupertinoAlertDialog`'s content area once stacked with text fields.
  Added `GroceryDialogRow` (a lightweight `CupertinoButton`-based row) for
  dialog contexts specifically; `CupertinoAlertDialog`'s own content area
  is already internally scrollable, so this was purely a sizing fix, not a
  scrolling one.
- Every native permission dialog (notifications, camera) fires fresh on
  every `flutter drive` install (iOS treats each reinstall as a first-ever
  ask), which made unattended e2e runs unreliable — these are OS-owned
  overlays outside Flutter's widget tree, so once one appears mid-run
  there's no way for the test harness to dismiss it. `skipPermissionPromptsForE2e`
  (`data/e2e_flags.dart`, `--dart-define=SKIP_PERMISSION_PROMPTS=true`,
  e2e-only, never set for real builds) gates every permission-request call
  site: the reminder-notification request, the Settings screen's
  request-or-open-Settings flow, and both `ImagePicker` call sites (confirm
  sheet, edit-item dialog). A denied/skipped permission was already a
  handled path everywhere it's checked (`createList`'s reminder is
  best-effort, per its doc comment).
- The notification dialog kept reappearing even with the flag set, because
  `flutter_local_notifications`' `DarwinInitializationSettings` requests
  notification permission by default as a side effect of `initialize()`
  itself (`requestAlertPermission`/`requestSoundPermission`/
  `requestBadgePermission` all default `true` in its constructor) —
  entirely independent of the explicit `requestPermissions()` call the
  flag originally only gated. Fixed by threading the flag into
  `DarwinInitializationSettings`'s constructor args too
  (`GroceryNotificationService._ensureInitialized`), for both `iOS` and
  `macOS`.
- Provider invalidation after a mutation (`ref.invalidate(...)`) is a real
  network round-trip; `pumpAndSettle()` can return before the refetch's
  frame lands, causing flaky "widget not found" failures independent of any
  theming change. `shell_flow_test.dart` now polls via a shared `_waitFor`
  helper after every mutating step instead of asserting immediately.
- **A write invalidates more than the screen you're on.** Every grocery
  provider is `autoDispose`, so it serves its cached value for as long as a
  listener is alive and only re-fetches when invalidated. Adding an item
  used to invalidate `groceryListItemsProvider` alone — but `addItem` also
  creates a catalog product and (when priced) a `purchase` price entry, so
  Catalog and Analytics kept serving stale, usually *empty* results until the
  app was killed and relaunched. `groceryAnalyticsProvider` was never
  invalidated anywhere at all. List detail now routes all four item-write
  paths (scan-add, catalog-add, edit, delete) through a single
  `_invalidateAfterItemWrite`. Delete counts too: `list_item_id` is
  `on delete set null`, so removing an item keeps its price entry but breaks
  the join to `grocery_lists.store`, silently moving that spend to
  "No store set".

## Navigation

The five top-level destinations — **Lists**, **Catalog**, **Analytics**,
**Tools**, **Settings** — sit behind a persistent bottom nav bar (`GroceryNavShell`),
wired via go_router's `StatefulShellRoute.indexedStack` with one branch per
tab. Each branch keeps its own navigation stack: pushing list detail or
product detail and switching tabs doesn't reset the other tabs' state. The
bar itself is a `GlassSurface` (not a stock `BottomNavigationBar`), so it
renders as a Liquid Glass panel on iOS 26+ and a flat Material surface
everywhere else — same split as `GlassAppBar` (CLAUDE.md's "Theming"
section). Only the Lists tab shows a back arrow in its app bar
(`GlassAppBar(leading: ...)`), since it's the branch that was reached by
pushing the whole shell from the dashboard — the other tabs are reached by
tapping, not by pushing further.

`GroceryNavShell._tabs` and the `StatefulShellBranch` list in
`grocery_subapp.dart` are matched **positionally** — index *n* of one is
index *n* of the other. Adding a tab means adding its branch at the same
position; getting this wrong silently routes a tab to the wrong screen
rather than failing to compile.

## Screens

| Screen | Purpose |
|---|---|
| Lists home | Nav bar's **Lists** tab. Three sections — **Active** (the one currently-started trip, shown as a banner fixed above the list, with its running total), **Upcoming** (planned lists — created but not yet started, each with a "Start" button and a reminder toggle, set on automatically at creation), **History** (finished lists); creating a list never auto-activates it, and only one active list is allowed at a time (blocked with a prompt if you try to start a second); create list (name, store, date **and time** via device date + time pickers) or duplicate a previous list's items as a restock; swipe a tile in Upcoming/History (with confirm) to delete the whole list; "new list" is a FAB |
| List detail | Pushed from a list row/banner (not a tab). Items with check-off; tapping an item opens a full edit dialog (name, photo, quantity, price — every field editable, not just qty/price, price required); a running total fixed above the list; the FAB opens "Scan barcode" / "Choose from catalog" — the only way to add an item — alongside an app-bar "finish trip" action |
| Settings | Nav bar's **Settings** tab. Timezone (drives reminder scheduling, not just display — see Timezone correctness above), currency (defaults to PHP), and Camera/Notifications permission status rows (status + tap-to-request-or-open-iOS-Settings, via `permission_handler`) |
| Scanner | Full-screen camera, targeting overlay, torch toggle. Two fallbacks: **"Enter barcode"** (primary — type the digits and still get the full catalog/API lookup, for damaged or unscannable labels) and **"No barcode — enter details manually"** (secondary, for items that have none) |
| Confirm sheet | Post-scan or post-catalog-pick: editable name/brand/**SKU**/qty/price/photo (camera or gallery, uploaded to the `grocery-photos` bucket — overrides any OFF image), price required, add to list. SKU is required too, unless "No barcode" is ticked (loose produce, repacks, palengke goods). In `catalogOnly` mode (Catalog's own add) qty/price are hidden and price stops being required — no trip means no purchase to record |
| Product detail | Pushed from a catalog row (not a tab). Catalog info (name, SKU/barcode, photo), category picker (assign/clear), price-trend **line chart** with a Day/Month/Year toggle (plots the *average* per bucket — summing repeat observations of one price would be meaningless), plus the raw entries as a list |
| Catalog | Nav bar's **Catalog** tab. Searchable by **name, SKU or brand**, filterable (category/has-photo/manual-vs-scanned) list of all my products — name, SKU, image, last-known price (derived from the price ledger, not a stored field); entry point to product detail; a FAB adds a product directly (scan or manual, same confirm sheet as a list); "Manage categories" app-bar action |
| Manage categories | Pushed from Catalog's app bar (not a tab). Create/rename/delete categories; deleting one leaves its products uncategorized; "new category" is a FAB. Every user starts with 16 seeded defaults (migration 0009) — all freely renamable/deletable |
| Analytics | Nav bar's **Analytics** tab. Total spend, spend-over-time **bar chart with a Day/Month/Year toggle**, spend by store, top products by spend — all from purchase-sourced price entries |
| Tools | Nav bar's **Tools** tab. A tape-style running-total calculator (accepts `3x25` quantity shorthand; entries are individually removable) and a read-only barcode lookup that checks your own catalog first, then the Open Food Facts family — answers "what is this / do I already own it" without creating anything |

## Edge cases to handle

- Barcode not in OFF → manual form, keep barcode attached for next time.
- No barcode at all (produce) → manual item, `barcode = null` (unique constraint allows many nulls).
- Same product, different sizes → different barcodes = different products; correct by design.
- Offline in store → known products still resolvable (catalog is server-side; Phase 2 accepts needing connectivity, Phase 3 revisits with local cache/drift).
- Price entered as total vs. unit → MVP treats price as **unit price**; UI labels it clearly.
- OFF etiquette: descriptive `User-Agent`, request only needed fields.

## Open questions (to settle during Phase 2 planning)

- Store list: keep free-text, or promote to a `grocery_stores` table once comparison-by-store matters?
- ~~Currency: single hardcoded currency for MVP~~ — settled: user-configurable per
  `subapp_settings`, defaults to **PHP (₱)**; see the Settings screen above.
- ~~Should "finish trip" require all items priced, or allow unpriced items
  (excluded from history)?~~ — settled: price is required at add/edit time
  (confirm sheet, edit-item dialog both validate), so every item is always
  priced by the time a trip finishes; no separate check needed.
