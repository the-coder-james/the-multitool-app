-- 0009: seed a starter set of grocery categories.
--
-- Categories are per-user rows (`grocery_categories.user_id`, RLS-scoped), so
-- "defaults" can't be a single shared table — every user needs their own copy.
-- Two halves, matching the 0001 signup-trigger pattern:
--
--   1. Backfill: give every existing user the starter set now.
--   2. Trigger: give every future user the same set at signup.
--
-- Names are PH-supermarket oriented (Meat & Poultry and Seafood split out,
-- since they're distinct aisles locally) but generic enough elsewhere.
-- Users remain free to rename/delete any of them — nothing here is special.

create or replace function public.grocery_default_categories(target_user uuid)
returns void
language plpgsql
security definer set search_path = ''
as $$
begin
  -- Seed only a user who has no categories at all. Without this guard,
  -- re-running would resurrect categories the user deliberately deleted and
  -- re-add originals they had renamed (a rename is a delete+insert as far as
  -- the unique constraint is concerned) -- verified locally: a user who
  -- renamed one and deleted two went from 14 rows back to 17.
  if exists (
    select 1 from public.grocery_categories where user_id = target_user
  ) then
    return;
  end if;

  -- on conflict: belt-and-braces for a concurrent signup racing this insert;
  -- the guard above already handles the ordinary re-run case.
  insert into public.grocery_categories (user_id, name)
  values
    (target_user, 'Produce'),
    (target_user, 'Meat & Poultry'),
    (target_user, 'Seafood'),
    (target_user, 'Dairy & Eggs'),
    (target_user, 'Bakery'),
    (target_user, 'Pantry & Canned'),
    (target_user, 'Rice & Grains'),
    (target_user, 'Noodles & Pasta'),
    (target_user, 'Snacks'),
    (target_user, 'Beverages'),
    (target_user, 'Frozen'),
    (target_user, 'Condiments & Sauces'),
    (target_user, 'Household'),
    (target_user, 'Personal Care'),
    (target_user, 'Baby'),
    (target_user, 'Pet')
  on conflict (user_id, name) do nothing;
end;
$$;

-- 1) Existing users.
do $$
declare
  u record;
begin
  for u in select id from auth.users loop
    perform public.grocery_default_categories(u.id);
  end loop;
end
$$;

-- 2) Future users. 0001's handle_new_user() already fires on auth.users
-- insert and owns the profiles row; extend it rather than adding a second
-- trigger, so ordering between the two stays deterministic.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, new.raw_user_meta_data ->> 'display_name');

  perform public.grocery_default_categories(new.id);

  return new;
end;
$$;
