-- 0008: index every foreign key that lacked one, and drop the dead
-- `grocery_price_entries.store` column.
--
-- Postgres indexes the referenced (parent) side of a foreign key via its
-- primary key, but never the referencing (child) column. Without that index
-- every join and every `on delete cascade` degrades to a sequential scan over
-- the child table. Eight FKs were unindexed:
--
--   grocery_list_items.list_id       -- fetchListItems: .eq('list_id', ...)
--   grocery_list_items.product_id    -- catalog joins
--   grocery_list_items.user_id       -- RLS predicate on every query
--   grocery_list_reminders.list_id   -- covered as the *trailing* column of
--                                    -- (user_id, list_id), so unusable for a
--                                    -- list_id-only lookup or FK cascade
--   grocery_lists.user_id            -- RLS predicate on every query
--   grocery_price_entries.list_item_id
--   grocery_price_entries.product_id -- fetchProductDetail: .eq('product_id', ...)
--   grocery_products.category_id     -- category filter + `on delete set null`
--
-- user_id indexes matter more here than table size suggests: every RLS policy
-- is `user_id = auth.uid()`, so *every* query filters on it.
--
-- `grocery_price_entries` already has (user_id, product_id, observed_at desc),
-- whose leading column covers user_id — so it is not repeated below. The
-- product_id index is still needed: product_id is not the leading column
-- there, so a product-only lookup cannot use it.

create index if not exists grocery_list_items_list_id_idx
  on grocery_list_items (list_id);
create index if not exists grocery_list_items_product_id_idx
  on grocery_list_items (product_id);
create index if not exists grocery_list_items_user_id_idx
  on grocery_list_items (user_id);

create index if not exists grocery_list_reminders_list_id_idx
  on grocery_list_reminders (list_id);

create index if not exists grocery_lists_user_id_idx
  on grocery_lists (user_id);

create index if not exists grocery_price_entries_list_item_id_idx
  on grocery_price_entries (list_item_id);
create index if not exists grocery_price_entries_product_id_idx
  on grocery_price_entries (product_id);

create index if not exists grocery_products_category_id_idx
  on grocery_products (category_id);

-- `grocery_price_entries.store` has never been written: both insert sites in
-- lib/subapps/grocery/data/grocery_repository.dart omit it, and analytics
-- deliberately reads store from `grocery_lists` by joining through
-- list_item_id (see fetchAnalyticsPurchases). Keeping a second, always-null
-- store column invites exactly the denormalization the price ledger avoids --
-- two places to write the same fact, one of them silently empty.
--
-- Dropping it makes `grocery_lists.store` the single source of truth. Guarded
-- so it is a no-op if a row ever did get a value, which would mean the
-- assumption above no longer holds and the drop needs a real backfill first.
-- Wrapped so a re-run is a no-op: once the column is gone the guard's own
-- `where store is not null` would fail to parse, so the existence check has
-- to gate the whole block. The count is run dynamically for the same reason.
do $$
declare
  leftover bigint;
begin
  if not exists (
    select 1 from information_schema.columns
    where table_schema = 'public'
      and table_name = 'grocery_price_entries'
      and column_name = 'store'
  ) then
    return;
  end if;

  execute 'select count(*) from grocery_price_entries where store is not null'
    into leftover;

  if leftover > 0 then
    raise exception
      'grocery_price_entries.store has % non-null row(s); backfill before dropping',
      leftover;
  end if;

  alter table grocery_price_entries drop column store;
end
$$;
