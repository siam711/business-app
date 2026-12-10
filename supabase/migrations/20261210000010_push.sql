-- পুশ নোটিফিকেশন: ফোনের টোকেন রাখা, নির্দিষ্ট গ্রাহকের নামে ব্যক্তিগত বার্তা।
-- পাঠানোর কাজ Edge Function (send-push) করে; সেটা আগে অ্যাডমিন কি না দেখে।

create table public.device_tokens (
  token text primary key check (length(token) between 20 and 4096),
  user_id uuid not null references auth.users (id) on delete cascade,
  updated_at timestamptz not null default now()
);
create index device_tokens_user_idx on public.device_tokens (user_id);
alter table public.device_tokens enable row level security;
revoke all on public.device_tokens from anon, authenticated;
grant all on public.device_tokens to service_role;

create table public.user_messages (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  title text not null check (length(trim(title)) > 0 and length(title) <= 120),
  body text check (body is null or length(body) <= 1000),
  created_at timestamptz not null default now()
);
create index user_messages_user_idx on public.user_messages (user_id, created_at desc);
alter table public.user_messages enable row level security;
create policy user_messages_select_own on public.user_messages
  for select to authenticated using (user_id = auth.uid());
revoke all on public.user_messages from anon, authenticated;
grant select on public.user_messages to authenticated;
grant all on public.user_messages to service_role;

grant select on public.app_admins to service_role;

-- ফোন নিজের টোকেন নিবন্ধন করে; একই ফোনে অন্য কেউ লগইন করলে টোকেন তার হয়ে যায়।
create function public.register_device_token(p_token text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'not_logged_in' using errcode = '42501'; end if;
  insert into public.device_tokens (token, user_id) values (p_token, auth.uid())
  on conflict (token) do update set user_id = auth.uid(), updated_at = now();
end $$;

create function public.unregister_device_token(p_token text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then return; end if;
  delete from public.device_tokens where token = p_token and user_id = auth.uid();
end $$;

-- নির্দিষ্ট একজন গ্রাহকের ইনবক্সে বার্তা (সবাইকে পাঠাতে admin_add_announcement)
create function public.admin_send_message(p_user uuid, p_title text, p_body text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.admin_guard();
  if length(trim(coalesce(p_title, ''))) = 0 or length(p_title) > 120
     or length(coalesce(p_body, '')) > 1000 then
    raise exception 'invalid_message' using errcode = '22023';
  end if;
  if not exists (select 1 from auth.users where id = p_user) then
    raise exception 'not_found' using errcode = 'P0002';
  end if;
  insert into public.user_messages (user_id, title, body)
    values (p_user, trim(p_title), nullif(trim(coalesce(p_body, '')), ''));
end $$;

revoke execute on function public.register_device_token(text), public.unregister_device_token(text),
  public.admin_send_message(uuid, text, text) from public, anon, authenticated;
grant execute on function public.register_device_token(text), public.unregister_device_token(text),
  public.admin_send_message(uuid, text, text) to authenticated;
