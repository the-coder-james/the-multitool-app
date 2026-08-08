-- 0004: `grocery-photos` Storage bucket for user-taken product photos
-- (docs/DATA_MODEL.md's Storage section). Path convention:
-- {user_id}/{product_id}.jpg — the leading folder is what the RLS-style
-- storage policy below checks against auth.uid().

insert into storage.buckets (id, name, public)
values ('grocery-photos', 'grocery-photos', false)
on conflict (id) do nothing;

create policy "own grocery photos"
  on storage.objects for all
  using (bucket_id = 'grocery-photos' and (storage.foldername(name))[1] = auth.uid()::text)
  with check (bucket_id = 'grocery-photos' and (storage.foldername(name))[1] = auth.uid()::text);
