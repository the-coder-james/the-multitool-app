# Architecture — The Multi Tool App

A single Flutter app acting as a **shell** (dashboard, profile/settings, optional sync) that hosts independent **sub-apps** registered through a common interface.

## Decisions (locked 2026-07-19)

| Area | Decision | Why |
|---|---|---|
| Framework | **Flutter (Dart)** | Owner preference; compare against existing RN project; first-class Supabase + Shorebird support |
| Backend | **Supabase free tier** | Auth + Postgres + Storage in one free service; RLS for data isolation |
| Target | **iOS, personal device** (free Apple ID sideload) | No $99/yr fee; Android is a free bonus later |
| OTA | **Shorebird** (free Hobby tier) | True Dart code push for Flutter; silent on-launch patching |
| Users | **Single user** | Simple email/password auth, trivial RLS (`user_id = auth.uid()`), designed so multi-user is additive not a rewrite |
| Barcode data | **Open Food Facts** + manual fallback | Free, official Dart package |

## Offline-first (revised 2026-08-08)

The app was originally Supabase-backed for reads and writes, and gated behind a
login. It is now **offline-first**: the device holds the data, and the backend is
an optional extra.

| Area | Decision | Why |
|---|---|---|
| Local store | **Drift (SQLite)** — `lib/core/db/` | Analytics and price comparison do real aggregation and joins over the price ledger; those are SQL, not map lookups. The 10 Postgres tables map ~1:1 |
| Source of truth | **The device.** No read path consults the server | The app must work fully with no account and no connection |
| Auth | **Optional, sync-only.** No route is gated | Gating the dashboard on a session blocks access to the user's *own local data* — including when there's no network to sign in over |
| Sync | **Explicit backup / restore**, one direction at a time | The schema carries no per-row change tracking (updated-at clocks, tombstones), so a real merge isn't possible yet. A half-built merge that silently drops edits is worse than a replace the user chose |
| Photos | **Local files**, not Storage + signed URLs | Signed URLs expire; the catalog would show broken images for photos the user still has |

Consequences worth knowing:

- **Row shape is preserved on purpose.** Queries return `Map<String, dynamic>` in
  PostgREST shape (snake_case keys, ISO-8601 date strings, nested maps for joins)
  so the models' `fromRow` factories, every screen, and the test suite were
  unchanged by the migration. See `lib/core/db/row_extensions.dart`.
- **Drift's generated row classes collide by name** with the hand-written models
  (`GroceryProduct`, `GroceryList`, `GroceryCategory`). Repositories `hide` them
  at the import; nothing outside `lib/core/db/` should import them.
- **`user_id` and RLS are gone locally.** Both existed to scope rows on a shared
  server; a local database file belongs to one person. Sync re-attaches
  `user_id` on the way out.
- ⚠️ **Drift ships native SQLite**, so the release introducing it needs
  `make ipa`, not `make patch` — see the OTA notes in `CLAUDE.md`. Query changes
  afterwards are pure Dart and patch normally.

## High-level structure

```
┌─────────────────────────────────────────────┐
│                 Flutter App                 │
│  ┌───────────┐ ┌───────────┐ ┌───────────┐  │
│  │ Dashboard │ │  Profile  │ │Login (opt)│  │   ← Shell (core)
│  └─────┬─────┘ └───────────┘ └───────────┘  │
│              SubApp registry                │
│  ┌────────────────┐ ┌────────────────────┐  │
│  │ Grocery Tracker│ │  future sub-apps…  │  │   ← Sub-apps (modules)
│  └───────┬────────┘ └─────────┬──────────┘  │
│          └───────────┬────────┘             │
│            ┌─────────▼──────────┐           │
│            │  Drift / SQLite    │           │   ← source of truth
│            │  (on device)       │           │
│            └─────────┬──────────┘           │
└──────────────────────┼──────────────────────┘
                       │ explicit backup / restore only
┌──────────────────────▼┐   ┌──────────────────┐
│    Supabase (free)    │   │ Open Food Facts  │ ← external, read-only
│    optional sync      │   │ + Open Prices    │
└───────────────────────┘   └──────────────────┘
```

Every arrow out of the device is optional. Nothing on a read path crosses it:
losing the network costs sync and third-party barcode lookups (which already
degrade to manual entry), never access to the user's own data.

## The sub-app contract

Each sub-app is a self-contained module implementing a small interface; the shell knows nothing about individual sub-apps beyond the registry.

```dart
abstract class SubApp {
  String get id;            // stable key, e.g. 'grocery'
  String get name;          // display name
  IconData get icon;        // dashboard tile icon
  List<RouteBase> get routes;   // go_router subtree mounted under /apps/<id>
  Widget? settingsScreen();     // optional per-sub-app settings
}

// Registered in one place; dashboard renders this list as tiles.
final subApps = <SubApp>[GrocerySubApp()];
```

Rules that keep it scalable:
- Sub-apps **never import each other**; shared code lives in `core/`.
- Each sub-app owns its DB tables (prefixed, e.g. `grocery_*`) and its own migrations.
- Per-sub-app user settings live in a generic `subapp_settings` table (jsonb), so adding a sub-app needs no schema change to the shell.

## Project layout (single package, module folders)

A single Flutter package with strict folder boundaries — melos/multi-package is overkill at this size and can be adopted later without changing the contract.

```
lib/
  main.dart               # bootstrap: Supabase init, Shorebird, runApp
  core/                   # shell-owned shared code
    auth/                 # session state, login/logout screens
    router/               # go_router config; mounts sub-app routes
    supabase/             # client provider, helpers
    theme/, widgets/      # shared UI
  shell/
    dashboard/            # tile grid from subApps registry
    profile/              # app details + settings screen
  subapps/
    registry.dart         # final subApps = [...]
    grocery/              # everything Grocery Tracker
      data/  domain/  ui/
supabase/
  migrations/             # SQL, versioned per feature
```

## Key package choices

| Concern | Package | Notes |
|---|---|---|
| Backend SDK | `supabase_flutter` | Auth + Postgrest + Storage |
| State management | `flutter_riverpod` | Compile-safe DI; pairs well with per-module providers |
| Routing | `go_router` | Declarative; sub-apps contribute route subtrees |
| Barcode scan | `mobile_scanner` | Apple Vision on iOS; needs `NSCameraUsageDescription` |
| Product lookup | `openfoodfacts` | Official Dart client; set global `User-Agent` |
| Local cache | `shared_preferences` → `drift` | Prefs-level cache in Phase 1; promote to drift if offline-first is wanted (Phase 2 decision) |
| Charts | `fl_chart` | Price-history graphs (Phase 2) |
| OTA | Shorebird CLI | Wraps `flutter build`; no code dependency |

## Cross-cutting behaviors

- **Auth**: email/password via Supabase Auth; session restored on launch; router redirects unauthenticated → login. Sign in with Apple deferred (needs paid dev account for proper capability).
- **Data isolation**: every table has `user_id uuid default auth.uid()` + RLS `user_id = auth.uid()` on all operations. Single-user today, multi-user-ready by construction.
- **Offline posture (Phase 1–2)**: read-through cache for OFF lookups (product-by-barcode stored in our own `grocery_products` table = permanent cache); app otherwise assumes connectivity. True offline queue is a Phase 2 backlog item — see [ROADMAP.md](ROADMAP.md).
- **Supabase pause mitigation**: weekly GitHub Actions ping + monthly `pg_dump` backup (free tier has no backups). Set up in Phase 0.5/1.
- **OTA workflow**: `shorebird release ios` for installable builds, `shorebird patch ios` for Dart-only changes. Native/plugin/asset changes require re-sideload (weekly re-sign happens anyway with a free Apple ID).

## Related docs

- [RESEARCH.md](RESEARCH.md) — competitor + service research behind these choices
- [DATA_MODEL.md](DATA_MODEL.md) — schema + RLS
- [ROADMAP.md](ROADMAP.md) — phases and exit criteria
- [sub-apps/GROCERY_TRACKER.md](sub-apps/GROCERY_TRACKER.md) — first sub-app spec
