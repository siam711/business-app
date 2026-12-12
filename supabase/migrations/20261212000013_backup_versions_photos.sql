-- ক্লাউড ব্যাকআপ: (১) সবার জন্য ফ্রি, (২) শেষ ৩টি সংস্করণ রাখে, (৩) কাস্টমারের ছবিও জমা থাকে।

-- ১ + ২: এক ব্যবহারকারীর একাধিক ব্যাকআপ; নতুন এলে ৩টির বেশি পুরোনোগুলো নিজে মুছে যায়।
alter table public.cloud_backups add column id uuid not null default gen_random_uuid();
alter table public.cloud_backups drop constraint cloud_backups_pkey;
alter table public.cloud_backups add primary key (id);
create index cloud_backups_user_time on public.cloud_backups (user_id, created_at desc);

drop policy backup_insert_own on public.cloud_backups;
drop policy backup_update_own on public.cloud_backups;
create policy backup_insert_own on public.cloud_backups
  for insert to authenticated with check (user_id = auth.uid());
-- আর বদলানো যায় না; শুধু নতুন সংস্করণ যোগ হয়
revoke update on public.cloud_backups from authenticated;
revoke insert on public.cloud_backups from authenticated;
grant insert (user_id, payload, row_count, schema_version, size_bytes)
  on public.cloud_backups to authenticated;

create function public.cloud_backups_keep3() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  delete from public.cloud_backups
  where user_id = new.user_id
    and id not in (
      select id from public.cloud_backups
      where user_id = new.user_id
      order by created_at desc, id desc
      limit 3);
  return null;
end $$;
revoke execute on function public.cloud_backups_keep3() from public, anon, authenticated;
create trigger cloud_backups_keep3 after insert on public.cloud_backups
  for each row execute function public.cloud_backups_keep3();

-- ৩: কাস্টমারের ছবি (ছোট, প্রতিটি আলাদা সারি)।
create table public.cloud_photos (
  user_id uuid not null default auth.uid(),
  name text not null check (name ~ '^[A-Za-z0-9._-]{1,80}$'),
  data text not null check (length(data) between 1 and 1500000),
  created_at timestamptz not null default now(),
  primary key (user_id, name)
);
alter table public.cloud_photos enable row level security;
create policy photo_select_own on public.cloud_photos
  for select to authenticated using (user_id = auth.uid());
create policy photo_insert_own on public.cloud_photos
  for insert to authenticated with check (user_id = auth.uid());
revoke all on public.cloud_photos from anon, authenticated;
grant select on public.cloud_photos to authenticated;
grant insert (user_id, name, data) on public.cloud_photos to authenticated;

-- এক ব্যবহারকারীর সর্বোচ্চ ৫০০টি ছবি
create function public.cloud_photos_limit() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if (select count(*) from public.cloud_photos where user_id = new.user_id) >= 500 then
    raise exception 'photo limit' using errcode = '54000';
  end if;
  return new;
end $$;
revoke execute on function public.cloud_photos_limit() from public, anon, authenticated;
create trigger cloud_photos_limit before insert on public.cloud_photos
  for each row execute function public.cloud_photos_limit();
