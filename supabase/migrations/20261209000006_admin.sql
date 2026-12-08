-- অ্যাপের মালিকের (অ্যাডমিন) জন্য নিয়ন্ত্রণ। অ্যাডমিন তালিকা শুধু ডেটাবেজ থেকে বদলানো যায়।
-- সব কাজ নিচের ফাংশনের ভেতর দিয়ে; প্রতিটি ফাংশন আগে অ্যাডমিন কি না দেখে।
create table public.app_admins (
  user_id uuid primary key references auth.users (id) on delete cascade,
  created_at timestamptz not null default now()
);
alter table public.app_admins enable row level security;
revoke all on public.app_admins from anon, authenticated;

create function public.is_admin() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.app_admins where user_id = auth.uid())
$$;

create function public.admin_guard() returns void
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.is_admin() then
    raise exception 'not_admin' using errcode = '42501';
  end if;
end $$;

create function public.admin_overview() returns json
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.admin_guard();
  return json_build_object(
    'users', (select count(*) from auth.users),
    'businesses', (select count(*) from public.businesses),
    'backups', (select count(*) from public.cloud_backups),
    'open_support', (select count(*) from public.support_requests where reply is null));
end $$;

create function public.admin_users()
returns table (id uuid, full_name text, phone text, email text, business_name text,
               joined_at timestamptz, last_backup_at timestamptz)
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.admin_guard();
  return query
    select u.id, p.full_name, p.phone, u.email::text, b.name, u.created_at, c.created_at
    from auth.users u
    left join public.profiles p on p.id = u.id
    left join public.businesses b on b.owner_id = u.id
    left join public.cloud_backups c on c.user_id = u.id
    order by u.created_at desc limit 500;
end $$;

create function public.admin_support_list()
returns table (id uuid, full_name text, phone text, message text, reply text,
               replied_at timestamptz, created_at timestamptz)
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.admin_guard();
  return query
    select s.id, p.full_name, p.phone, s.message, s.reply, s.replied_at, s.created_at
    from public.support_requests s
    left join public.profiles p on p.id = s.user_id
    order by (s.reply is null) desc, s.created_at desc limit 200;
end $$;

create function public.admin_reply_support(p_id uuid, p_reply text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.admin_guard();
  if length(trim(coalesce(p_reply, ''))) = 0 or length(p_reply) > 1000 then
    raise exception 'invalid_reply' using errcode = '22023';
  end if;
  update public.support_requests set reply = trim(p_reply), replied_at = now() where id = p_id;
end $$;

create function public.admin_announcements()
returns table (id uuid, title text, body text, active boolean, created_at timestamptz)
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.admin_guard();
  return query select a.id, a.title, a.body, a.active, a.created_at
    from public.announcements a order by a.created_at desc limit 100;
end $$;

create function public.admin_add_announcement(p_title text, p_body text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.admin_guard();
  if length(trim(coalesce(p_title, ''))) = 0 or length(p_title) > 120
     or length(coalesce(p_body, '')) > 1000 then
    raise exception 'invalid_notice' using errcode = '22023';
  end if;
  insert into public.announcements (title, body)
    values (trim(p_title), nullif(trim(coalesce(p_body, '')), ''));
end $$;

create function public.admin_set_announcement_active(p_id uuid, p_active boolean) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.admin_guard();
  update public.announcements set active = p_active where id = p_id;
end $$;

revoke execute on function
  public.is_admin(), public.admin_guard(), public.admin_overview(), public.admin_users(),
  public.admin_support_list(), public.admin_reply_support(uuid, text),
  public.admin_announcements(), public.admin_add_announcement(text, text),
  public.admin_set_announcement_active(uuid, boolean)
  from public, anon, authenticated;
grant execute on function
  public.is_admin(), public.admin_overview(), public.admin_users(),
  public.admin_support_list(), public.admin_reply_support(uuid, text),
  public.admin_announcements(), public.admin_add_announcement(text, text),
  public.admin_set_announcement_active(uuid, boolean)
  to authenticated;
