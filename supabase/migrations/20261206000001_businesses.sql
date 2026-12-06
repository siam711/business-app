-- ব্যবসা: প্রতি অ্যাকাউন্টে ঠিক একটি। এই ফাইল প্রকাশের পর আর বদলানো যাবে না;
-- পরিবর্তন লাগলে নতুন নম্বরের ফাইল যোগ হবে।
create table public.businesses (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null unique default auth.uid()
    references auth.users (id) on delete restrict,
  owner_name text not null check (length(trim(owner_name)) > 0),
  name text not null check (length(trim(name)) > 0),
  address text,
  business_type text not null check (business_type in (
    'grocery','mobile_shop','clothing','pharmacy','restaurant',
    'wholesale','retail','service','other')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.businesses enable row level security;

create policy businesses_select on public.businesses
  for select to authenticated using (owner_id = (select auth.uid()));
create policy businesses_insert on public.businesses
  for insert to authenticated with check (owner_id = (select auth.uid()));
create policy businesses_update on public.businesses
  for update to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

-- মোছার অনুমতি নেই
revoke all on public.businesses from anon, authenticated;
grant select, insert on public.businesses to authenticated;
grant update (owner_name, name, address, business_type, updated_at)
  on public.businesses to authenticated;
