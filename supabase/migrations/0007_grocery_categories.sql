-- 0007: user-managed product categories, replacing the unused free-text
-- `grocery_products.category` column (never surfaced in the app). A
-- category is now a real named row the user creates/renames/deletes
-- (Catalog app bar's "Manage categories"), assigned per-product via a
-- nullable FK so products can remain uncategorized.

create table grocery_categories (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users on delete cascade,
  name       text not null,
  created_at timestamptz not null default now(),
  unique (user_id, name)
);

alter table grocery_categories enable row level security;
create policy "own rows" on grocery_categories
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());

alter table grocery_products add column category_id uuid references grocery_categories on delete set null;
alter table grocery_products drop column category;
