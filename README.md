# The Multi Tool

An offline-first iOS app that acts as a **shell** — dashboard, profile, optional
sync — hosting independent **sub-apps** behind one small contract. Everything
runs on-device: no account required, no network required.

Built with Flutter, SQLite (drift), and Riverpod, with optional Supabase sync
and Shorebird over-the-air patching.

## Sub-apps

| | What it does |
|---|---|
| **Grocery Tracker** | Barcode scanning, a product catalog, shopping lists with reminders, and a price ledger that powers spend analytics and price comparison over time |
| **Wi-Fi Security Checker** | Runs local network probes (captive portal, DNS, TLS, gateway ports, encryption) against a bundled advisory dataset and reports a verdict with per-probe findings |

## Architecture

The device is the source of truth. A local SQLite database holds every table;
Supabase is an *optional* sync target reached only through an explicit backup or
restore, never on a read path.

```
      Dashboard · Profile · Login (optional)
                     │
            SubApp registry
                     │
      ┌──────────────┴──────────────┐
  Grocery Tracker           Wi-Fi Checker
      └──────────────┬──────────────┘
              Drift / SQLite            ← source of truth
                     │
        explicit backup / restore
                     ▼
            Supabase (optional)
```

Design notes worth knowing before changing things:

- **No route is gated on a session.** Gating the dashboard would lock a user out
  of their own local data whenever the network is down.
- **Sync is backup/restore, not a merge.** The schema carries no per-row change
  tracking, so two-way reconciliation would have to guess which side wins.
- **Sub-apps never touch the theming package directly** — they use the shared
  `GlassAppBar` / `GlassSurface` wrappers, which fall back to a plain Material
  look on anything below iOS 26.

Full detail: [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md),
[`docs/DATA_MODEL.md`](docs/DATA_MODEL.md), [`docs/ROADMAP.md`](docs/ROADMAP.md).

## Getting started

Requires the Flutter SDK (Dart ≥ 3.12) and Xcode for iOS builds.

```bash
flutter pub get
dart run build_runner build   # generate the drift schema (or: make db-gen)
make run                      # run on the simulator
```

The app is fully functional at this point — no backend setup needed.

```bash
make test      # unit + widget tests
make analyze   # static analysis
make e2e       # drive the shell flow on the simulator
```

Sync is optional. To enable it, point the app at a Supabase project and apply
the migrations in [`supabase/`](supabase/):

```bash
flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
```

## If you fork this

Three things are deliberately left blank, because they identify *you* rather
than the project:

| What | Why it's blank | How to set it |
|---|---|---|
| **Signing team** | Someone else's team ID only causes signing errors on your machine | Xcode → *Signing & Capabilities*; a free Apple ID works |
| **Bundle id** | `com.themultitool.app` is a placeholder — change it to your own reverse-DNS id | `ios/Runner.xcodeproj` |
| **Open Food Facts contact** | [OFF](https://openfoodfacts.org) asks clients to identify themselves so they can reach whoever is responsible for the traffic — that should be you, not the original author | `--dart-define=OFF_CONTACT=you@example.com` |

The app runs fine without any of them; only device builds and courteous OFF
usage need them set.

See [`docs/SETUP.md`](docs/SETUP.md) for the local stack and the
build/release/patch workflow.

## Adding a sub-app

Implement the `SubApp` contract in
[`lib/subapps/subapp.dart`](lib/subapps/subapp.dart) and add it to
[the registry](lib/subapps/registry.dart). The shell knows nothing about
individual sub-apps beyond that entry — registering one is what puts it on the
dashboard and in the navigation drawer.

[`lib/subapps/wifi/`](lib/subapps/wifi/) is the smaller of the two to read as a
reference.

## License

MIT — see [LICENSE](LICENSE).
