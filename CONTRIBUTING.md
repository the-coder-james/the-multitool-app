# Contributing

Thanks for taking a look. This is a personal project built in the open, so
issues and pull requests are welcome but reviewed as time allows.

## Getting set up

```bash
flutter pub get
dart run build_runner build   # or: make db-gen
make run
```

No backend is required — the app is offline-first and fully functional against
its local SQLite store.

## Before opening a pull request

```bash
make analyze   # must be clean; CI treats warnings as failures
make test      # unit + widget tests
make e2e       # simulator flow, if you touched UI or data flow
```

## Things worth knowing before you change code

These are the constraints that are easy to violate by accident. The longer
versions live in [`CLAUDE.md`](CLAUDE.md) and [`docs/`](docs/).

- **The device is the source of truth.** Repositories read and write locally and
  never `await` the network on a read path. Supabase is optional sync.
- **Don't gate a route on a session.** The app must work fully signed-out; a
  redirect would lock users out of their own data when offline.
- **`supabaseClientProvider` is nullable.** Null means no backend is configured.
  Handle it rather than forcing with `!`.
- **Repositories return `Map<String, dynamic>` in PostgREST shape** — snake_case
  keys, ISO-8601 date strings, nested maps for joins — because the model classes'
  `fromRow` factories parse that. Use the `.toRowMap()` extensions.
- **Drift's generated row classes collide by name** with the hand-written models
  (`GroceryProduct`, `GroceryList`, `GroceryCategory`). `hide` them at the import;
  don't use them outside `lib/core/db/`.
- **Use `GlassAppBar` / `GlassSurface`**, never a hand-rolled `AppBar` or
  frosted container — they centralize the iOS 26 vs. fallback branching.
- **SQLite timestamps have second resolution.** Any "newest row" query needs an
  explicit tiebreak; this shipped as a real bug once.

## Adding a sub-app

Implement the `SubApp` contract in `lib/subapps/subapp.dart` and register it in
`lib/subapps/registry.dart`. `lib/subapps/wifi/` is the smaller of the two
existing sub-apps to read as a reference. The shell should need no changes
beyond the registry entry — if it does, that's worth raising in the PR.

Don't add your own back button: `GlassAppBar` puts the shared navigation drawer
in the leading slot of any screen that has nothing to pop, so registering is all
it takes to be reachable and exitable.

## Commit messages

Conventional-commit style (`feat:`, `fix:`, `chore:`, `docs:`), with a scope
where it helps: `fix(grocery): …`.
