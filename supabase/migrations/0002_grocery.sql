-- 0002: Grocery Tracker sub-app — products, lists, items, price ledger, RLS.
-- See docs/sub-apps/GROCERY_TRACKER.md and docs/DATA_MODEL.md.

create table grocery_products (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users on delete cascade,
  barcode    text,                            -- null for produce/manual items
  name       text not null,
  brand      text,
  category   text,
  unit       text,                            -- 'each' | 'kg' | 'L' | ...
  image_url  text,                            -- Supabase Storage path or OFF url
  off_synced boolean not null default false,  -- true if fields came from Open Food Facts
  created_at timestamptz not null default now(),
  unique (user_id, barcode)                   -- one catalog row per barcode per user
);

create table grocery_lists (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users on delete cascade,
  name       text not null,
  store      text,                            -- free text now; stores table later if needed
  status     text not null default 'active',  -- 'active' | 'shopping' | 'done'
  shopped_at timestamptz,                     -- set when trip completed
  created_at timestamptz not null default now()
);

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
  store       text,
  source      text not null default 'purchase',  -- 'purchase' | 'shelf_check'
  list_item_id uuid references grocery_list_items on delete set null,
  observed_at timestamptz not null default now()
);
create index on grocery_price_entries (user_id, product_id, observed_at desc);

alter table grocery_products enable row level security;
create policy "own rows" on grocery_products
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());

alter table grocery_lists enable row level security;
create policy "own rows" on grocery_lists
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());

alter table grocery_list_items enable row level security;
create policy "own rows" on grocery_list_items
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());

alter table grocery_price_entries enable row level security;
create policy "own rows" on grocery_price_entries
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());
