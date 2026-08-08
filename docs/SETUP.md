# Dev Setup — The Multi Tool App

How to go from fresh clone → app running on the iPhone. Verified 2026-07-19 on macOS 26.5 / Xcode 26.6.

## Toolchain (one-time)

| Tool | Install | Verified version |
|---|---|---|
| Xcode + iOS SDK | App Store | 26.6 |
| CocoaPods | preinstalled | 1.16.2 |
| Flutter SDK | `brew install --cask flutter` | 3.44.6 stable |
| Supabase CLI | `brew install supabase/tap/supabase` | 2.102.0 |
| Shorebird CLI | `curl -sSfL https://raw.githubusercontent.com/shorebirdtech/install/main/install.sh -o /tmp/sb.sh && bash /tmp/sb.sh` | 1.6.113 (bundles Flutter 3.44.6) |
| GitHub CLI | `brew install gh` | 2.92.0 |

`flutter doctor` must show ✓ for Flutter and Xcode (Android section can stay ✗ — we don't target it yet).

**Shortcuts**: common commands are wrapped in the [Makefile](../Makefile) —
run `make` to list them (`make run`, `make e2e`, `make db-reset`, …).

## Run on the iPhone

```sh
flutter pub get
flutter devices          # iPhone appears when on the same Wi-Fi (wireless) or via cable
flutter run -d <device-id>
```

Signing is automatic once you set your own team. `DEVELOPMENT_TEAM` in
`ios/Runner.xcodeproj` is intentionally blank — open the project in Xcode and
pick your Apple ID under *Signing & Capabilities*, or set it from the command
line. A **free** personal Apple ID works; see the Tier A/B note in
[ROADMAP.md](ROADMAP.md) for which entitlements that rules out.
Bundle id: `com.themultitool.app` (change it to your own reverse-DNS id).

First install on a device: on the iPhone go to
**Settings → General → VPN & Device Management** and trust the developer profile.

### The 7-day re-sign routine (free Apple ID)

The provisioning profile expires every **7 days**; the app then refuses to launch.
- Reconnect the iPhone and run `flutter run` (or `flutter install`) — rebuilding re-signs and the app (and its data) stays in place.
- Shorebird OTA patches keep working *within* a valid profile window, but cannot extend it.
- Escape hatches: AltStore/Sideloadly auto-refresh, or the $99/yr Apple Developer Program.

## Supabase — local Docker stack (primary dev target)

Runs alongside other local Supabase projects: this project owns the **5435x**
port block (`sbd-gym-app` owns 5433x). Ports live in `supabase/config.toml`.

```sh
supabase start    # boots Docker stack, applies supabase/migrations/
supabase stop     # frees resources; data persists in a Docker volume
supabase status   # URLs + keys
```

| Service | URL |
|---|---|
| API (use in app) | http://127.0.0.1:54351 |
| Studio | http://127.0.0.1:54353 |
| Postgres | postgresql://postgres:postgres@127.0.0.1:54352/postgres |
| Mailpit (auth emails) | http://127.0.0.1:54354 |

### When `supabase stop` half-fails

`supabase stop` sometimes reports `tried to kill container, but did not receive an
exit event` and leaves the stack in a broken middle state: a few containers keep
running while the rest sit `Exited (137)`. `supabase start` then refuses with
"already running", so the stack never actually recovers.

The symptom that matters is a **`{"message":"name resolution failed"}` 503 from any
PostgREST call** — Kong is up and resolving, but `supabase_rest_*` is not running for
it to reach. In the app this surfaces as a `PostgrestException` from whatever loads
first (the shell's theme controller, typically), so it looks like an app bug rather
than an infrastructure one.

Check what actually survived, including stopped containers, then restart them:

```sh
docker ps -a --format '{{.Names}}\t{{.Status}}' | grep the-multitool
docker start supabase_rest_the-multitool supabase_storage_the-multitool \
             supabase_realtime_the-multitool supabase_pg_meta_the-multitool
curl -s "http://127.0.0.1:54351/rest/v1/" -H "apikey: <anon key>"   # sanity check
```

A `supabase db reset` also drops the e2e test user, so recreate it afterwards (below).

**Running on the physical iPhone**: the phone can't see `127.0.0.1` — use the
Mac's LAN IP instead (same Wi-Fi), e.g.:

```sh
flutter run --dart-define=SUPABASE_URL=http://$(ipconfig getifaddr en0):54351 \
            --dart-define=SUPABASE_ANON_KEY=sb_publishable_ACJWlzQHlZjBrEguHvfOxg_3BJgxAaH
```

The LAN IP can change with DHCP — re-check with `ipconfig getifaddr en0`.
The publishable key above is the CLI's shared local-dev default (same for
every local project) — fine to commit, never valid against a hosted project.
Note the local stack binds to 0.0.0.0, so it's reachable by any device on
your LAN while running.

New migration: `supabase migration new <description>` → edit the SQL →
`supabase db reset` (rebuilds local DB from all migrations).

The app's build-time defaults ([lib/core/env.dart](../lib/core/env.dart))
already point at this local stack, so `flutter run` on the **simulator**
needs no `--dart-define` at all.

### End-to-end test (simulator)

Drives login → dashboard → sub-app → profile → sign-out against the local
stack, saving screenshots to `screenshots/` (gitignored):

```sh
make e2e        # shell flow: launch → grocery trip → profile
make e2e-wifi   # Wi-Fi checker flow
```

**No backend and no test user required.** The app is offline-first, so both
flows run entirely against the on-device store — the targets deliberately point
`SUPABASE_URL` at a closed port to prove it.

Use the `make` targets rather than calling `flutter drive` directly: they also
pass `SKIP_PERMISSION_PROMPTS=true` and pre-grant camera/photos. Without that,
iOS raises permission dialogs the harness cannot dismiss, and while one is up
*nothing* in the app is hit-testable — every finder returns zero, which looks
like a missing widget rather than a blocked screen.

### Signing in (only needed to exercise sync)

Account creation is disabled on purpose (`supabase/config.toml`), so the app's
signup screen will always fail against this stack — that is expected, not a bug.
Create the single owner account out of band:

```sh
make test-user   # phase1-check@example.com / test-123456, via the admin API
```

⚠️ **`[auth.email] enable_signup` must stay `true`.** The CLI maps it straight
onto `GOTRUE_EXTERNAL_EMAIL_ENABLED`, so setting it false disables the whole
email provider — *sign-in included* — and every login returns HTTP 422
`email_provider_disabled`. Signup is blocked one level up at
`[auth] enable_signup = false`, which is the switch that actually separates
"create an account" from "log in".

## Supabase — hosted project (later, for real data)

One-time (requires browser login):

```sh
supabase login                      # opens browser
supabase projects create the-multitool --org-id <org> --region ap-southeast-1 --db-password <strong-pw>
supabase link --project-ref <ref>
supabase db push                    # applies migrations
```

After the initial setup, migrations are applied by CI on merge — see
[Database migrations](#database-migrations-ci) below. Run `db push` by hand only
for the first link, or to recover when CI is unavailable.

App gets credentials at build time — never committed. Put them in `.env.prod`
(gitignored) and `make ipa` / `make patch` pick them up automatically; for a
one-off run pass them directly:

```sh
flutter run --dart-define=SUPABASE_URL=https://<ref>.supabase.co \
            --dart-define=SUPABASE_ANON_KEY=<anon-key>
```

The URL + anon (publishable) key ship inside every app binary — RLS is the
real security boundary; keeping them out of git is hygiene. The **database
password and `service_role` key bypass RLS**: password manager only, never in
the repo, an env file, or the app.

### Keep-alive (free tier pauses after 7 idle days)

[.github/workflows/supabase-keepalive.yml](../.github/workflows/supabase-keepalive.yml)
pings the project Mon+Thu. After creating the Supabase project, set repo secrets:

```sh
gh secret set SUPABASE_URL --body "https://<ref>.supabase.co"
gh secret set SUPABASE_ANON_KEY --body "<anon-key>"
```

### Database migrations (CI)

[.github/workflows/db-migrate.yml](../.github/workflows/db-migrate.yml) runs
`supabase db push` whenever a push to `main` touches `supabase/migrations/**`,
so schema changes reach the hosted project without a manual step. It also
verifies afterwards that no local migration is left unapplied, and fails loudly
if any is.

This exists because migrations were previously manual while
`ota-patch.yml` shipped Dart code automatically — that gap left `0002`–`0007`
unapplied in production long after the Grocery sub-app merged, so every
`grocery_*` table returned `PGRST205` on device.

Two additional secrets (beyond the shared `SUPABASE_URL`):

```sh
gh secret set SUPABASE_ACCESS_TOKEN --body "<personal-access-token>"  # dashboard → account → tokens
gh secret set SUPABASE_DB_PASSWORD --body "<db-password>"
```

Until both exist the workflow no-ops (skips green). `SUPABASE_PROJECT_REF` is
optional — the ref is otherwise derived from `SUPABASE_URL`.

**Schema and code deploy in parallel, not in order.** A push touching both
`lib/**` and `supabase/migrations/**` starts this workflow and `ota-patch.yml`
at the same time. Additive migrations are safe; for a *breaking* schema change,
merge the migration on its own first, let this workflow finish, then merge the
code.

Until the secrets exist the workflow no-ops (skips green).

## Shorebird (OTA patches)

One-time (requires account login):

```sh
shorebird login          # opens browser (free Hobby tier)
shorebird init           # creates shorebird.yaml, registers the app
```

Then: `shorebird release ios` for installable builds, `shorebird patch ios`
for Dart-only OTA updates. Native/plugin/asset changes need a full re-install.

### Sideload builds via Sideloadly (no Xcode signing needed)

When Xcode's Apple-ID session is broken (or you just prefer it), build an
**unsigned** release IPA and let Sideloadly sign + install it — Sideloadly
talks to Apple directly with your Apple ID:

```sh
make ipa    # shorebird release ios --no-codesign → ~/Desktop/the-multitool-<version>.ipa
```

- The backend URL is baked in at build time, resolved by
  `scripts/backend-env.sh`: explicit `SUPABASE_URL`/`SUPABASE_ANON_KEY` env
  vars > `.env.prod` (gitignored; fill in once the hosted project exists) >
  the Mac's current LAN IP against the local stack. `.env.local` documents
  the local-stack values (already the app's compile-time defaults).
- Shorebird refuses duplicate release versions. `make ipa` checks this up front
  (before the ~2min archive) and, on a clash, prompts for the bump by change
  type — patch (fixes), minor (new feature/sub-app), major (overhaul), or just
  the build number for a rebuild of the same code — then writes `pubspec.yaml`.
  **Don't push that bump until the build succeeds**: `ota-patch.yml` patches
  whatever version `pubspec.yaml` names, so pushing early targets a release
  that doesn't exist yet and fails the workflow.
- OTA patches: `make patch` — it passes the **same dart-defines** as `make ipa`;
  a bare `shorebird patch ios` would silently revert the backend URL to
  127.0.0.1. If the Mac's LAN IP changes, `make patch` also fixes the
  installed app over the air.
- Shorebird OTA works on Sideloadly installs (re-signing doesn't touch the
  updater), but patches can't extend the 7-day cert — use Sideloadly's
  Wi-Fi auto-refresh for that.

### Auto-patch from CI

[.github/workflows/ota-patch.yml](../.github/workflows/ota-patch.yml) ships an
OTA patch on every push to `main` that touches app code. It skips (green)
until three repo secrets exist — activate it once the hosted Supabase project
is live (a CI patch must bake the same backend as the installed release):

```sh
# API key: create at https://console.shorebird.dev (login:ci is deprecated)
gh secret set SHOREBIRD_TOKEN --body "<api-key>"
gh secret set SUPABASE_URL --body "https://<ref>.supabase.co"   # shared with keep-alive
gh secret set SUPABASE_ANON_KEY --body "<anon-key>"
```

## Repo

Trunk = `main`. Feature branches merge via PR; CI runs analyze + tests on each.
