-- 0005: two independent Grocery Tracker features that both touch
-- grocery_lists — bundled into one migration since they're additive and
-- non-conflicting (docs/sub-apps/GROCERY_TRACKER.md):
--
-- 1. Explicit "planned" status: a newly created list no longer
--    auto-activates just because its list_date isn't in the future.
--    Status becomes 'planned' | 'active' | 'done' (was 'active' | 'shopping'
--    | 'done' in 0002, but 'shopping' was never actually used by the app —
--    "active" was always derived from list_date, not a real status value).
--    The user now explicitly starts shopping via a "Start shopping" action,
--    which flips a list from 'planned' to 'active'. Only one list may be
--    'active' at a time (enforced by the app, same as before), but many
--    lists may sit as 'planned' concurrently.
--
-- 2. grocery_list_reminders: iOS-Reminders-style custom notification rules
--    attached to a list (typically a planned one) — a list can have zero or
--    more reminders, each an absolute trigger time plus an optional repeat
--    rule. Scheduling/cancelling actual iOS local notifications is handled
--    client-side (flutter_local_notifications); this table is the durable
--    record so reminders survive app restarts and can be re-scheduled.

-- Backfill: every existing non-done list was being treated as either
-- "active" (today's the current trip) or effectively planned (future
-- list_date, shown in the Upcoming section) by the old date-inference
-- logic. Preserve that observed behavior exactly, once, before dropping the
-- old default and inference.
update grocery_lists
   set status = case
     when status = 'done' then 'done'
     when list_date > current_date then 'planned'
     else 'active'
   end;

alter table grocery_lists alter column status set default 'planned';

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

alter table grocery_list_reminders enable row level security;
create policy "own rows" on grocery_list_reminders
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());
