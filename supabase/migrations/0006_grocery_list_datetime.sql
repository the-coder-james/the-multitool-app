-- 0006: grocery_lists.list_date widens from `date` to `timestamptz` so the
-- New List dialog can capture a specific time-of-day, not just a day — the
-- reminder feature (migration 0005) already needed a precise trigger time,
-- and the list's own planned time should be capturable the same way.
-- Existing rows get midnight local-equivalent (implicit UTC midnight),
-- preserving the date they already had.

alter table grocery_lists
  alter column list_date type timestamptz using list_date::timestamptz,
  alter column list_date set default now();
