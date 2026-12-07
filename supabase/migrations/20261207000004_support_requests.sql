-- সাপোর্টে পাঠানো বার্তা। ব্যবহারকারী শুধু নিজেরটা দেখে ও পাঠায়;
-- উত্তর (reply) অ্যাপের মালিক Supabase ড্যাশবোর্ড থেকে লেখেন।
create table public.support_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid(),
  message text not null check (length(trim(message)) > 0 and length(message) <= 1000),
  reply text,
  replied_at timestamptz,
  created_at timestamptz not null default now()
);

alter table public.support_requests enable row level security;

create policy support_select_own on public.support_requests
  for select to authenticated using (user_id = auth.uid());
create policy support_insert_own on public.support_requests
  for insert to authenticated with check (user_id = auth.uid());

revoke all on public.support_requests from anon, authenticated;
grant select on public.support_requests to authenticated;
grant insert (message) on public.support_requests to authenticated;
