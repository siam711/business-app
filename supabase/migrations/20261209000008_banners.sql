-- হোম পাতার স্লাইডিং ব্যানার। ছবি সবার দেখার জন্য খোলা বাকেটে থাকে;
-- ছবি তোলা/মোছা ও ব্যানার বদলানো শুধু অ্যাডমিন পারে।
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('banners', 'banners', true, 3145728, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

create policy banners_storage_admin_insert on storage.objects
  for insert to authenticated with check (bucket_id = 'banners' and public.is_admin());
create policy banners_storage_admin_delete on storage.objects
  for delete to authenticated using (bucket_id = 'banners' and public.is_admin());

create table public.banners (
  id uuid primary key default gen_random_uuid(),
  image_path text not null check (length(image_path) between 1 and 200 and image_path !~ '[/\\]'),
  title text check (title is null or length(title) <= 80),
  link_url text check (link_url is null or (link_url ~ '^https://[^ ]+$' and length(link_url) <= 500)),
  active boolean not null default true,
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);
alter table public.banners enable row level security;
create policy banners_select_active on public.banners
  for select to authenticated using (active);
revoke all on public.banners from anon, authenticated;
grant select on public.banners to authenticated;

create function public.admin_banners()
returns table (id uuid, image_path text, title text, link_url text, active boolean, sort_order integer)
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.admin_guard();
  return query select b.id, b.image_path, b.title, b.link_url, b.active, b.sort_order
    from public.banners b order by b.sort_order, b.created_at;
end $$;

create function public.admin_add_banner(p_path text, p_title text, p_link text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.admin_guard();
  if (select count(*) from public.banners) >= 20 then
    raise exception 'too_many_banners' using errcode = '22023';
  end if;
  insert into public.banners (image_path, title, link_url, sort_order)
  values (p_path, nullif(trim(coalesce(p_title, '')), ''), nullif(trim(coalesce(p_link, '')), ''),
          coalesce((select max(sort_order) from public.banners), 0) + 1);
end $$;

create function public.admin_set_banner_active(p_id uuid, p_active boolean) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.admin_guard();
  update public.banners set active = p_active where id = p_id;
end $$;

-- মোছা ব্যানারের ছবির নাম ফেরত দেয়, যাতে অ্যাপ ছবিও মুছতে পারে
create function public.admin_delete_banner(p_id uuid) returns text
language plpgsql security definer set search_path = '' as $$
declare path text;
begin
  perform public.admin_guard();
  delete from public.banners where id = p_id returning image_path into path;
  return path;
end $$;

-- উপরে (p_up = true) বা নিচে সরায়: পাশের ব্যানারের সাথে জায়গা বদল
create function public.admin_move_banner(p_id uuid, p_up boolean) returns void
language plpgsql security definer set search_path = '' as $$
declare me record; other record;
begin
  perform public.admin_guard();
  select * into me from public.banners where id = p_id;
  if not found then return; end if;
  if p_up then
    select * into other from public.banners
      where (sort_order, created_at, id) < (me.sort_order, me.created_at, me.id)
      order by sort_order desc, created_at desc, id desc limit 1;
  else
    select * into other from public.banners
      where (sort_order, created_at, id) > (me.sort_order, me.created_at, me.id)
      order by sort_order, created_at, id limit 1;
  end if;
  if not found then return; end if;
  if me.sort_order = other.sort_order then
    -- একই ক্রম সংখ্যা থাকলে আগে আলাদা করে নিই
    update public.banners set sort_order = sort_order + (case when id = me.id then 1 else 0 end)
      where id in (me.id, other.id);
    select * into me from public.banners where id = p_id;
  end if;
  update public.banners set sort_order = other.sort_order where id = me.id;
  update public.banners set sort_order = me.sort_order where id = other.id;
end $$;

revoke execute on function public.admin_banners(), public.admin_add_banner(text, text, text),
  public.admin_set_banner_active(uuid, boolean), public.admin_delete_banner(uuid),
  public.admin_move_banner(uuid, boolean) from public, anon, authenticated;
grant execute on function public.admin_banners(), public.admin_add_banner(text, text, text),
  public.admin_set_banner_active(uuid, boolean), public.admin_delete_banner(uuid),
  public.admin_move_banner(uuid, boolean) to authenticated;
