-- অ্যাপের নিজস্ব নোটিশ। শুধু অ্যাপের মালিক (Supabase ড্যাশবোর্ড থেকে) যোগ করেন।
create table public.announcements (
  id uuid primary key default gen_random_uuid(),
  title text not null check (length(trim(title)) > 0),
  body text,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

alter table public.announcements enable row level security;

create policy announcements_select on public.announcements
  for select to authenticated using (active);

revoke all on public.announcements from anon, authenticated;
grant select on public.announcements to authenticated;
