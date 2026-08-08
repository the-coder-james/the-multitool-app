-- 0010: Wi-Fi Security Checker sub-app — docs/sub-apps/WIFI_SECURITY_CHECKER.md
--
-- Two tables: a scan is one assessment run, a finding is one probe's result
-- within that run. Findings are rows rather than a jsonb blob on the scan so
-- "how has this network's verdict trended" stays a plain SQL query — the same
-- reasoning that gave the Grocery sub-app a `grocery_price_entries` ledger
-- instead of a price column on the product.
--
-- Nullability note: `ssid`/`bssid`/`security_type`/`vendor` are all nullable
-- by design, not by oversight. Reading them needs Apple's
-- `com.apple.developer.networking.wifi-info` entitlement, which a free
-- personal Apple ID team cannot provision (see the spec's "Tier A / Tier B"
-- split). Tier A writes rows with those columns null and the history UI
-- groups them as "Unidentified network"; Tier B fills them in with no schema
-- change. `gateway_ip` is NOT in that bucket — it needs no entitlement.
--
-- Privacy: an SSID/BSSID pair is effectively a geolocation, so these rows are
-- RLS-scoped per user like every other table here, and the sub-app's Settings
-- screen offers "clear scan history" to delete them outright.

create table wifi_scans (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null default auth.uid() references auth.users on delete cascade,
  -- Network identity (Tier B only; null under Tier A).
  ssid          text,
  bssid         text,
  security_type text check (security_type in ('open', 'wep', 'personal', 'enterprise', 'unknown')),
  vendor        text,
  -- Reachable without any entitlement.
  gateway_ip    inet,
  verdict       text not null check (verdict in ('safe', 'caution', 'unsafe')),
  created_at    timestamptz not null default now()
);

create table wifi_findings (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users on delete cascade,
  scan_id    uuid not null references wifi_scans on delete cascade,
  probe      text not null check (probe in ('captive_portal', 'dns', 'tls', 'gateway_ports', 'encryption')),
  severity   text not null check (severity in ('info', 'low', 'medium', 'high', 'critical')),
  -- `unknown` = the probe errored or timed out. Distinct from `pass` so a
  -- degraded check never silently reads as a clean bill of health.
  status     text not null check (status in ('pass', 'fail', 'unknown')),
  title      text not null,
  detail     text,
  advice     text,
  -- Dataset entry ids that matched (e.g. 'OPEN-NET', 'WPS-PIXIE'). Advisory
  -- identifiers from our bundled JSON, not a CVE-database join.
  matched_ids text[] not null default '{}',
  created_at timestamptz not null default now()
);

alter table wifi_scans enable row level security;
create policy "own rows" on wifi_scans
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());

alter table wifi_findings enable row level security;
create policy "own rows" on wifi_findings
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Index every FK's referencing column (the 0008 lesson: Postgres indexes the
-- parent side via its PK but never the child, so joins and cascading deletes
-- degrade to sequential scans without these).
create index wifi_scans_user_id_idx on wifi_scans (user_id);
create index wifi_findings_user_id_idx on wifi_findings (user_id);
create index wifi_findings_scan_id_idx on wifi_findings (scan_id);

-- History is always "my scans, newest first"; the partial-free composite
-- serves that ordering directly.
create index wifi_scans_user_created_idx on wifi_scans (user_id, created_at desc);

-- Tier B groups history per network. Partial: Tier A rows have a null ssid
-- and would otherwise bloat the index for a lookup they can never satisfy.
create index wifi_scans_user_ssid_idx on wifi_scans (user_id, ssid)
  where ssid is not null;
