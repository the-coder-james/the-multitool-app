-- 0001: shell schema — profiles, subapp_settings, RLS, signup trigger.
-- See docs/DATA_MODEL.md.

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

alter table profiles enable row level security;
create policy "own rows" on profiles
  for all using (id = auth.uid()) with check (id = auth.uid());

alter table subapp_settings enable row level security;
create policy "own rows" on subapp_settings
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Create a profiles row for every new auth user.
create function public.handle_new_user()
returns trigger
language plpgsql
security definer set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, new.raw_user_meta_data ->> 'display_name');
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();
