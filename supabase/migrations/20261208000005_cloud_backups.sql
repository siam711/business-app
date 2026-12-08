-- ক্লাউড ব্যাকআপ: প্রতি ব্যবহারকারীর সর্বশেষ একটি ব্যাকআপ (সংকুচিত ডেটা)।
-- ব্যবহারকারী শুধু নিজেরটা দেখে, বানায় ও বদলায়; অন্যেরটা দেখা বা মোছা যায় না।
create table public.cloud_backups (
  user_id uuid primary key default auth.uid(),
  payload text not null check (length(payload) > 0 and length(payload) <= 20000000),
  row_count integer not null check (row_count >= 0),
  schema_version integer not null check (schema_version > 0),
  size_bytes integer not null check (size_bytes >= 0),
  created_at timestamptz not null default now()
);

alter table public.cloud_backups enable row level security;

create policy backup_select_own on public.cloud_backups
  for select to authenticated using (user_id = auth.uid());
create policy backup_insert_own on public.cloud_backups
  for insert to authenticated with check (user_id = auth.uid());
create policy backup_update_own on public.cloud_backups
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

revoke all on public.cloud_backups from anon, authenticated;
grant select on public.cloud_backups to authenticated;
grant insert (user_id, payload, row_count, schema_version, size_bytes, created_at)
  on public.cloud_backups to authenticated;
grant update (payload, row_count, schema_version, size_bytes, created_at)
  on public.cloud_backups to authenticated;
