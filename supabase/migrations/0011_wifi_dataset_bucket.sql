-- 0011: `wifi-dataset` Storage bucket for the Wi-Fi Checker's vulnerability
-- dataset — docs/sub-apps/WIFI_SECURITY_CHECKER.md §6.
--
-- Why a bucket rather than a table: the dataset is a single versioned JSON
-- document the app already knows how to parse from its bundled asset. Serving
-- the identical shape over Storage means the remote path reuses the same
-- parser, and updating the dataset is a file upload rather than a migration.
--
-- Why this matters at all: the dataset ships as a bundled asset, and adding or
-- changing a bundled asset changes the compiled asset catalog, which fails a
-- Shorebird patch with UnpatchableChangeException (CLAUDE.md). Without a
-- remote source, every new vulnerability entry would need a full `make ipa`
-- and a re-sideload. With one, dataset updates are decoupled from app releases
-- entirely — which is the right shape for security data that changes on its
-- own schedule.
--
-- Public read is deliberate. The dataset contains no user data and no secrets:
-- it is a curated list of well-known, already-public advisories (open networks
-- are unsafe, telnet is plaintext, WPS Pixie Dust exists). Requiring auth to
-- read it would buy nothing and would break the offline-first story, since a
-- device with a broken network is exactly when the checker runs.
--
-- Writes stay restricted to authenticated users; in practice the owner uploads
-- via the Supabase dashboard or CLI. Single-user app, so this is not a
-- meaningful trust boundary today, but leaving writes open to anon would be
-- gratuitous.

insert into storage.buckets (id, name, public)
values ('wifi-dataset', 'wifi-dataset', true)
on conflict (id) do nothing;

create policy "wifi dataset public read"
  on storage.objects for select
  using (bucket_id = 'wifi-dataset');

create policy "wifi dataset authenticated write"
  on storage.objects for insert
  to authenticated
  with check (bucket_id = 'wifi-dataset');

create policy "wifi dataset authenticated update"
  on storage.objects for update
  to authenticated
  using (bucket_id = 'wifi-dataset')
  with check (bucket_id = 'wifi-dataset');
