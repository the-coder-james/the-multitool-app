# Data Model — The Multi Tool App

Shell tables are unprefixed; each sub-app prefixes its tables (`grocery_*`).

**Two stores, one model (since 2026-08-08).** The app is offline-first: the
device holds the data and the Postgres schema below is now the *sync target*,
written only by an explicit backup and read only by an explicit restore.

| | Local (source of truth) | Supabase (optional) |
|---|---|---|
| Engine | SQLite via drift — `lib/core/db/tables.dart` | Postgres |
| Defined by | Dart table classes | the SQL in this document |
| `user_id` + RLS | **absent** — one device, one person | present; attached during backup |
| Ids | client-side UUIDv4 (`newId()`) | `gen_random_uuid()` default |
| Timestamps | `DateTime` (stored as Unix seconds) | `timestamptz` |

The two stay column-for-column aligned so a row maps across without
translation. Queries return rows in **PostgREST shape** — snake_case keys,
ISO-8601 date strings, nested maps for joins — so the models' `fromRow`
factories work against either (`lib/core/db/row_extensions.dart`).

Two SQLite-specific notes, both of which the local schema handles explicitly:

- **Foreign keys are off by default.** `PRAGMA foreign_keys = ON` runs in
  `beforeOpen`; without it every `on delete cascade` / `set null` below is
  silently inert.
- **Timestamps have second resolution**, so two rows written in the same second
  tie exactly. Anything picking "the newest row" must break that tie explicitly
  — see `fetchCatalog`'s last-known-price selection.

## Shell

```sql
-- Mirrors auth.users; created by trigger on signup.
create table profiles (
  id           uuid primary key references auth.users on delete cascade,
  display_name text,
  settings     jsonb not null default '{}',   -- app-wide prefs (theme, etc.)
  created_at   timestamptz not null default now()
);

-- Generic per-sub-app settings; no schema change needed per new sub-app.
create table subapp_settings (
  user_id    uuid not null references auth.users on delete cascade,
  subapp_id  text not null,                   -- e.g. 'grocery'
  enabled    boolean not null default true,
  sort_order int not null default 0,
  settings   jsonb not null default '{}',
  primary key (user_id, subapp_id)
);
```

## Grocery Tracker sub-app

Design idea: **products** are the catalog (one row per distinct item, permanent cache of Open Food Facts lookups), **lists + items** are shopping trips, and **price entries** are the ledger that powers history/comparison. A price entry is written automatically when a list item gets a price, and can also be added standalone ("saw it on the shelf, didn't buy").

`grocery_products` deliberately has no fixed `price` column: name, `barcode` (the
SKU/unique identifier), and `image_url` describe the item, but price varies by
store and time by design — that's the whole point of the price-history feature.
Anywhere the UI shows "a product's price" (e.g. the Catalog screen), it's the
latest `grocery_price_entries` row for that product, derived at query time, not
stored redundantly on the product.

```sql
-- User-managed, named (migration 0007) — replaces the earlier unused
-- free-text `grocery_products.category` column. Created/renamed/deleted
-- from Catalog's "Manage categories" screen; assigned per-product via the
-- nullable FK below (products may remain uncategorized).
--
-- Migration 0009 seeds 16 starter categories per user: a backfill loop for
-- existing users plus an extension of 0001's handle_new_user() trigger for
-- future signups. The seeding function no-ops when the user already has any
-- category, so re-running it can't resurrect ones they deleted or renamed.
create table grocery_categories (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users on delete cascade,
  name       text not null,
  created_at timestamptz not null default now(),
  unique (user_id, name)
);

create table grocery_products (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references auth.users on delete cascade,
  barcode     text,                            -- null for produce/manual items
  name        text not null,
  brand       text,
  category_id uuid references grocery_categories on delete set null,
  unit        text,                            -- 'each' | 'kg' | 'L' | ...
  image_url   text,                            -- Supabase Storage path or OFF url
  off_synced  boolean not null default false,  -- true if fields came from Open Food Facts
  created_at  timestamptz not null default now(),
  unique (user_id, barcode)                   -- one catalog row per barcode per user
);

create table grocery_lists (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users on delete cascade,
  name       text not null,
  store      text,                            -- free text now; stores table later if needed
  status     text not null default 'planned', -- 'planned' | 'active' | 'done'
  list_date  timestamptz not null default now(),  -- planned shopping date+time; user-editable (migration 0006)
  shopped_at timestamptz,                     -- set when trip completed
  created_at timestamptz not null default now()
);

-- One list is "active" (currently being shopped) only once the user
-- explicitly starts it — creating a list never auto-activates it, even if
-- list_date is today (migration 0005). Many lists may sit as 'planned'
-- concurrently; only one may be 'active' (enforced in the app).
create table grocery_list_reminders (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users on delete cascade,
  list_id    uuid not null references grocery_lists on delete cascade,
  trigger_at timestamptz not null,              -- next (or only) fire time
  repeat     text,                               -- null | 'daily' | 'weekly' | 'monthly' | 'yearly'
  notification_id int not null,                  -- local id passed to flutter_local_notifications
  created_at timestamptz not null default now()
);
create index on grocery_list_reminders (user_id, list_id);

create table grocery_list_items (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users on delete cascade,
  list_id    uuid not null references grocery_lists on delete cascade,
  product_id uuid not null references grocery_products,
  quantity   numeric not null default 1,
  price      numeric(10,2),                   -- unit price actually paid (nullable until known)
  checked    boolean not null default false,
  created_at timestamptz not null default now()
);

-- The price ledger. Source of truth for history & comparison.
create table grocery_price_entries (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references auth.users on delete cascade,
  product_id  uuid not null references grocery_products on delete cascade,
  price       numeric(10,2) not null,         -- per unit
  source      text not null default 'purchase',  -- 'purchase' | 'shelf_check'
  list_item_id uuid references grocery_list_items on delete set null,
  observed_at timestamptz not null default now()
);
create index on grocery_price_entries (user_id, product_id, observed_at desc);
```

The ledger carries no `store` column. It had one until migration 0008, but
nothing ever wrote it — store belongs to the trip, so it lives on
`grocery_lists` and is reached from an entry by joining through `list_item_id`.
Two columns holding the same fact, one always null, is precisely the
denormalization this ledger exists to avoid.

Migration 0008 also indexes every foreign key. Postgres indexes the parent side
of an FK via its primary key but never the child column, so an unindexed FK
turns joins and `on delete cascade` into sequential scans. The `user_id`
indexes carry extra weight here because every RLS policy filters on
`user_id = auth.uid()` — that predicate is on *every* query the app makes.

### Price comparison queries the model must serve

- Last paid price for product X (and at store Y) → latest `grocery_price_entries` row.
- Min / max / average over time window → aggregate over entries.
- "Is this a good price?" at scan time → compare scanned/entered price vs. history.
- Trip total vs. previous trip for the same store → join items per list.

## RLS (identical pattern on every table)

```sql
alter table grocery_products enable row level security;
create policy "own rows" on grocery_products
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());
-- repeat for profiles (id = auth.uid()), subapp_settings, grocery_lists,
-- grocery_list_items, grocery_price_entries, grocery_list_reminders,
-- grocery_categories
```

## Storage

Bucket `grocery-photos` (private): user-taken product photos, path `{user_id}/{product_id}.jpg`, storage policy mirroring RLS (migration 0004). OFF-sourced images are hot-linked by URL, not copied (saves the 1 GB quota). Since the bucket is private, the app reads a signed URL (`createSignedUrl`, 1-year expiry) rather than the public URL.

## Migration conventions

- SQL files in `supabase/migrations/`, applied via Supabase CLI (`supabase db push`), named `NNNN_description.sql`.
- Shell schema = migration 0001; grocery = 0002+. Each future sub-app starts its own migration file.
