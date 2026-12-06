-- ব্যবহারকারীর নাম ও মোবাইল নম্বর। ইমেইল ও পাসওয়ার্ড Supabase auth-এ থাকে।
create table public.profiles (
  id uuid primary key references auth.users (id) on delete restrict,
  full_name text not null check (length(trim(full_name)) > 0),
  phone text not null unique check (phone ~ '^01[3-9][0-9]{8}$'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

create policy profiles_select on public.profiles
  for select to authenticated using (id = (select auth.uid()));
create policy profiles_update on public.profiles
  for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

revoke all on public.profiles from anon, authenticated;
grant select on public.profiles to authenticated;
-- নম্বর যাচাই ছাড়া বদলানো যাবে না, তাই শুধু নাম বদলানো যায়
grant update (full_name, updated_at) on public.profiles to authenticated;

-- অ্যাকাউন্ট খোলার সময় নাম ও নম্বর থেকে প্রোফাইল নিজে তৈরি হয়
create function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.raw_user_meta_data ? 'full_name' and new.raw_user_meta_data ? 'phone' then
    insert into public.profiles (id, full_name, phone)
    values (new.id, new.raw_user_meta_data ->> 'full_name',
            new.raw_user_meta_data ->> 'phone');
  end if;
  return new;
end $$;
revoke execute on function public.handle_new_user() from public, anon, authenticated;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();
