-- এক অ্যাকাউন্টে একাধিক ব্যবসা (সর্বোচ্চ ৫টি)।
alter table public.businesses drop constraint businesses_owner_id_key;
create index businesses_owner_idx on public.businesses (owner_id, created_at);

create function public.businesses_limit() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if (select count(*) from public.businesses where owner_id = new.owner_id) >= 5 then
    raise exception 'business_limit' using errcode = '54000';
  end if;
  return new;
end $$;
revoke execute on function public.businesses_limit() from public, anon, authenticated;

create trigger businesses_limit_trg before insert on public.businesses
  for each row execute function public.businesses_limit();

-- গ্রাহক তালিকায় প্রতি গ্রাহকের একটাই সারি (প্রথম ব্যবসার নাম)
create or replace function public.admin_users()
returns table (id uuid, full_name text, phone text, email text, business_name text,
               joined_at timestamptz, last_backup_at timestamptz, subscription_expires_at timestamptz)
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.admin_guard();
  return query
    select u.id, p.full_name, p.phone, u.email::text,
           (select b.name from public.businesses b where b.owner_id = u.id
             order by b.created_at limit 1),
           u.created_at, c.created_at, s.expires_at
    from auth.users u
    left join public.profiles p on p.id = u.id
    left join public.cloud_backups c on c.user_id = u.id
    left join public.subscriptions s on s.user_id = u.id
    order by u.created_at desc limit 500;
end $$;
