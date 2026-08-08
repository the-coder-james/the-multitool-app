-- 0003: grocery_lists gets a user-editable planned shopping date (defaults to
-- today at creation time, editable via a date picker in the UI). Distinct
-- from created_at (row insert time) and shopped_at (trip-finish time).

alter table grocery_lists add column list_date date not null default current_date;
