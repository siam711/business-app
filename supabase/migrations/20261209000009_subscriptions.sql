-- সাবস্ক্রিপশন: প্ল্যান (মূল্য সার্ভারে), হাতে-পরিশোধ (বিকাশ/নগদ) অনুরোধ, মেয়াদ, সেটিংস।
-- পেওয়াল (paywall_enforced) শুরুতে বন্ধ: মালিক অ্যাডমিন থেকে চালু না করা পর্যন্ত কিছু আটকায় না।
create table public.subscription_plans (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(name) between 1 and 40),
  months integer not null check (months between 1 and 36),
  price_paisa integer not null check (price_paisa between 0 and 100000000),
  active boolean not null default true,
  sort_order integer not null default 0
);

create table public.app_settings (
  key text primary key check (key in ('bkash_number', 'nagad_number', 'paywall_enforced', 'payment_note')),
  value text not null default '' check (length(value) <= 300)
);

create table public.subscriptions (
  user_id uuid primary key references auth.users (id) on delete cascade,
  expires_at timestamptz not null,
  updated_at timestamptz not null default now()
);

create table public.payment_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  plan_id uuid references public.subscription_plans (id) on delete set null,
  plan_name text not null,
  months integer not null,
  amount_paisa integer not null,
  method text not null check (method in ('bkash', 'nagad')),
  sender_number text not null check (sender_number ~ '^01[3-9][0-9]{8}$'),
  trx_id text not null check (trx_id ~ '^[A-Z0-9]{6,20}$'),
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  reject_reason text check (reject_reason is null or length(reject_reason) <= 200),
  created_at timestamptz not null default now(),
  decided_at timestamptz,
  unique (method, trx_id)
);
create index payment_requests_user_idx on public.payment_requests (user_id, created_at desc);
create index payment_requests_status_idx on public.payment_requests (status, created_at);

alter table public.subscription_plans enable row level security;
alter table public.app_settings enable row level security;
alter table public.subscriptions enable row level security;
alter table public.payment_requests enable row level security;

create policy plans_select_active on public.subscription_plans
  for select to authenticated using (active);
create policy settings_select_all on public.app_settings
  for select to authenticated using (true);
create policy subscriptions_select_own on public.subscriptions
  for select to authenticated using (user_id = auth.uid());
create policy payments_select_own on public.payment_requests
  for select to authenticated using (user_id = auth.uid());

revoke all on public.subscription_plans, public.app_settings, public.subscriptions,
  public.payment_requests from anon, authenticated;
grant select on public.subscription_plans, public.app_settings, public.subscriptions to authenticated;
grant select (id, plan_name, months, amount_paisa, method, trx_id, status, reject_reason, created_at)
  on public.payment_requests to authenticated;

insert into public.subscription_plans (name, months, price_paisa, sort_order) values
  ('১ মাস', 1, 6000, 1), ('৩ মাস', 3, 17000, 2), ('৬ মাস', 6, 32000, 3), ('১২ মাস', 12, 60000, 4);
insert into public.app_settings (key, value) values
  ('bkash_number', ''), ('nagad_number', ''), ('paywall_enforced', 'false'), ('payment_note', '');

-- ব্যাকআপ নেওয়া যাবে কি না: পেওয়াল বন্ধ থাকলে সবাই, চালু থাকলে শুধু মেয়াদি গ্রাহক।
create function public.can_backup() returns boolean
language sql stable security definer set search_path = '' as $$
  select coalesce((select value from public.app_settings where key = 'paywall_enforced'), 'false') <> 'true'
    or exists (select 1 from public.subscriptions where user_id = auth.uid() and expires_at > now())
$$;
revoke execute on function public.can_backup() from public, anon;
grant execute on function public.can_backup() to authenticated;

drop policy backup_insert_own on public.cloud_backups;
drop policy backup_update_own on public.cloud_backups;
create policy backup_insert_own on public.cloud_backups
  for insert to authenticated with check (user_id = auth.uid() and public.can_backup());
create policy backup_update_own on public.cloud_backups
  for update to authenticated using (user_id = auth.uid())
  with check (user_id = auth.uid() and public.can_backup());

create function public.my_subscription() returns json
language plpgsql stable security definer set search_path = '' as $$
declare exp timestamptz;
begin
  select expires_at into exp from public.subscriptions where user_id = auth.uid();
  return json_build_object(
    'expires_at', exp,
    'active', coalesce(exp > now(), false),
    'enforced', coalesce((select value from public.app_settings where key = 'paywall_enforced'), 'false') = 'true',
    'bkash_number', coalesce((select value from public.app_settings where key = 'bkash_number'), ''),
    'nagad_number', coalesce((select value from public.app_settings where key = 'nagad_number'), ''),
    'note', coalesce((select value from public.app_settings where key = 'payment_note'), ''));
end $$;

-- দাম ও মাস সার্ভার প্ল্যান থেকে নেয়, অ্যাপের পাঠানো সংখ্যায় ভরসা করে না।
create function public.submit_payment_request(p_plan uuid, p_method text, p_sender text, p_trx text)
returns uuid
language plpgsql security definer set search_path = '' as $$
declare pl record; new_id uuid; trx text := upper(trim(coalesce(p_trx, '')));
begin
  if auth.uid() is null then raise exception 'not_logged_in' using errcode = '42501'; end if;
  select * into pl from public.subscription_plans where id = p_plan and active;
  if not found then raise exception 'invalid_plan' using errcode = '22023'; end if;
  if (select count(*) from public.payment_requests
        where user_id = auth.uid() and status = 'pending') >= 3 then
    raise exception 'too_many_pending' using errcode = '54000';
  end if;
  insert into public.payment_requests (user_id, plan_id, plan_name, months, amount_paisa, method, sender_number, trx_id)
  values (auth.uid(), pl.id, pl.name, pl.months, pl.price_paisa, p_method, trim(coalesce(p_sender, '')), trx)
  returning id into new_id;
  return new_id;
end $$;

create function public.admin_payment_requests(p_status text)
returns table (id uuid, user_id uuid, full_name text, phone text, email text, plan_name text,
               months integer, amount_paisa integer, method text, sender_number text, trx_id text,
               status text, reject_reason text, created_at timestamptz)
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.admin_guard();
  return query
    select r.id, r.user_id, p.full_name, p.phone, u.email::text, r.plan_name, r.months, r.amount_paisa,
           r.method, r.sender_number, r.trx_id, r.status, r.reject_reason, r.created_at
    from public.payment_requests r
    join auth.users u on u.id = r.user_id
    left join public.profiles p on p.id = r.user_id
    where p_status is null or r.status = p_status
    order by (r.status = 'pending') desc, r.created_at desc limit 200;
end $$;

create function public.admin_decide_payment(p_id uuid, p_approve boolean, p_reason text) returns void
language plpgsql security definer set search_path = '' as $$
declare r record;
begin
  perform public.admin_guard();
  select * into r from public.payment_requests where id = p_id for update;
  if not found then raise exception 'not_found' using errcode = 'P0002'; end if;
  if r.status <> 'pending' then raise exception 'already_decided' using errcode = '22023'; end if;
  if p_approve then
    update public.payment_requests set status = 'approved', decided_at = now() where id = p_id;
    insert into public.subscriptions (user_id, expires_at)
    values (r.user_id, now() + make_interval(months => r.months))
    on conflict (user_id) do update
      set expires_at = greatest(public.subscriptions.expires_at, now()) + make_interval(months => r.months),
          updated_at = now();
  else
    update public.payment_requests
      set status = 'rejected', decided_at = now(),
          reject_reason = nullif(left(trim(coalesce(p_reason, '')), 200), '')
      where id = p_id;
  end if;
end $$;

create function public.admin_grant_subscription(p_user uuid, p_months integer) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.admin_guard();
  if p_months is null or p_months < 1 or p_months > 36 then
    raise exception 'invalid_months' using errcode = '22023';
  end if;
  insert into public.subscriptions (user_id, expires_at)
  values (p_user, now() + make_interval(months => p_months))
  on conflict (user_id) do update
    set expires_at = greatest(public.subscriptions.expires_at, now()) + make_interval(months => p_months),
        updated_at = now();
end $$;

create function public.admin_plans()
returns table (id uuid, name text, months integer, price_paisa integer, active boolean, sort_order integer)
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.admin_guard();
  return query select s.id, s.name, s.months, s.price_paisa, s.active, s.sort_order
    from public.subscription_plans s order by s.sort_order, s.months;
end $$;

create function public.admin_save_plan(p_id uuid, p_name text, p_months integer, p_price integer,
                                       p_active boolean, p_sort integer) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.admin_guard();
  if p_id is null then
    insert into public.subscription_plans (name, months, price_paisa, active, sort_order)
    values (trim(p_name), p_months, p_price, coalesce(p_active, true), coalesce(p_sort, 0));
  else
    update public.subscription_plans
      set name = trim(p_name), months = p_months, price_paisa = p_price,
          active = coalesce(p_active, active), sort_order = coalesce(p_sort, sort_order)
      where id = p_id;
  end if;
end $$;

create function public.admin_settings() returns table (key text, value text)
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.admin_guard();
  return query select s.key, s.value from public.app_settings s order by s.key;
end $$;

create function public.admin_set_setting(p_key text, p_value text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.admin_guard();
  update public.app_settings set value = coalesce(p_value, '') where key = p_key;
  if not found then raise exception 'unknown_setting' using errcode = '22023'; end if;
end $$;

create or replace function public.admin_overview() returns json
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.admin_guard();
  return json_build_object(
    'users', (select count(*) from auth.users),
    'businesses', (select count(*) from public.businesses),
    'backups', (select count(*) from public.cloud_backups),
    'open_support', (select count(*) from public.support_requests where reply is null),
    'paid', (select count(*) from public.subscriptions where expires_at > now()),
    'pending_payments', (select count(*) from public.payment_requests where status = 'pending'));
end $$;

-- গ্রাহক তালিকায় সাবস্ক্রিপশনের মেয়াদও দেখানো
drop function public.admin_users();
create function public.admin_users()
returns table (id uuid, full_name text, phone text, email text, business_name text,
               joined_at timestamptz, last_backup_at timestamptz, subscription_expires_at timestamptz)
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.admin_guard();
  return query
    select u.id, p.full_name, p.phone, u.email::text, b.name, u.created_at, c.created_at, s.expires_at
    from auth.users u
    left join public.profiles p on p.id = u.id
    left join public.businesses b on b.owner_id = u.id
    left join public.cloud_backups c on c.user_id = u.id
    left join public.subscriptions s on s.user_id = u.id
    order by u.created_at desc limit 500;
end $$;
revoke execute on function public.admin_users() from public, anon, authenticated;
grant execute on function public.admin_users() to authenticated;

revoke execute on function public.my_subscription(), public.submit_payment_request(uuid, text, text, text),
  public.admin_payment_requests(text), public.admin_decide_payment(uuid, boolean, text),
  public.admin_grant_subscription(uuid, integer), public.admin_plans(),
  public.admin_save_plan(uuid, text, integer, integer, boolean, integer),
  public.admin_settings(), public.admin_set_setting(text, text) from public, anon, authenticated;
grant execute on function public.my_subscription(), public.submit_payment_request(uuid, text, text, text),
  public.admin_payment_requests(text), public.admin_decide_payment(uuid, boolean, text),
  public.admin_grant_subscription(uuid, integer), public.admin_plans(),
  public.admin_save_plan(uuid, text, integer, integer, boolean, integer),
  public.admin_settings(), public.admin_set_setting(text, text) to authenticated;
