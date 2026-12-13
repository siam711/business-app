-- অ্যাডমিনের যোগ করা আমল (দোয়া/আয়াত/হাদিস)। সবাই চালুগুলো পড়তে পারে;
-- যোগ, বদল, মোছা ও "আজকের আমল" ঠিক করা শুধু অ্যাডমিন পারে।
create table public.amols (
  id uuid primary key default gen_random_uuid(),
  section text not null default 'দোয়া' check (length(section) between 1 and 40),
  title text not null check (length(title) between 1 and 80),
  arabic text check (arabic is null or length(arabic) <= 800),
  bangla text check (bangla is null or length(bangla) <= 800),
  meaning text not null check (length(meaning) between 1 and 1200),
  source text not null check (length(source) between 1 and 80),
  when_text text check (when_text is null or length(when_text) <= 80),
  active boolean not null default true,
  show_on date,
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);
create unique index amols_show_on_uniq on public.amols (show_on) where show_on is not null;
alter table public.amols enable row level security;
create policy amols_select_active on public.amols
  for select to authenticated using (active);
revoke all on public.amols from anon, authenticated;
grant select on public.amols to authenticated;

create function public.admin_amols()
returns table (id uuid, section text, title text, arabic text, bangla text, meaning text,
               source text, when_text text, active boolean, show_on date, sort_order integer)
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.admin_guard();
  return query select a.id, a.section, a.title, a.arabic, a.bangla, a.meaning, a.source,
      a.when_text, a.active, a.show_on, a.sort_order
    from public.amols a order by a.created_at desc;
end $$;

-- p_id খালি হলে নতুন, নইলে বদল
create function public.admin_save_amol(p_id uuid, p_section text, p_title text, p_arabic text,
  p_bangla text, p_meaning text, p_source text, p_when text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare rid uuid;
begin
  perform public.admin_guard();
  if p_id is null then
    if (select count(*) from public.amols) >= 500 then
      raise exception 'too_many' using errcode = '22023';
    end if;
    insert into public.amols (section, title, arabic, bangla, meaning, source, when_text)
    values (trim(p_section), trim(p_title), nullif(trim(coalesce(p_arabic, '')), ''),
            nullif(trim(coalesce(p_bangla, '')), ''), trim(p_meaning), trim(p_source),
            nullif(trim(coalesce(p_when, '')), ''))
    returning id into rid;
  else
    update public.amols set section = trim(p_section), title = trim(p_title),
      arabic = nullif(trim(coalesce(p_arabic, '')), ''),
      bangla = nullif(trim(coalesce(p_bangla, '')), ''),
      meaning = trim(p_meaning), source = trim(p_source),
      when_text = nullif(trim(coalesce(p_when, '')), '')
    where id = p_id returning id into rid;
  end if;
  return rid;
end $$;

create function public.admin_set_amol_active(p_id uuid, p_active boolean) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.admin_guard();
  update public.amols set active = p_active where id = p_id;
end $$;

-- নির্দিষ্ট দিনে এই আমল হোমে দেখাবে (একদিনে একটাই; আগেরটা সরে যায়)। p_date null হলে তারিখ মোছে।
create function public.admin_set_amol_date(p_id uuid, p_date date) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.admin_guard();
  if p_date is not null then
    update public.amols set show_on = null where show_on = p_date and id <> p_id;
  end if;
  update public.amols set show_on = p_date, active = case when p_date is null then active else true end
    where id = p_id;
end $$;

create function public.admin_delete_amol(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.admin_guard();
  delete from public.amols where id = p_id;
end $$;

revoke execute on function public.admin_amols(), public.admin_save_amol(uuid, text, text, text, text, text, text, text),
  public.admin_set_amol_active(uuid, boolean), public.admin_set_amol_date(uuid, date),
  public.admin_delete_amol(uuid) from public, anon, authenticated;
grant execute on function public.admin_amols(), public.admin_save_amol(uuid, text, text, text, text, text, text, text),
  public.admin_set_amol_active(uuid, boolean), public.admin_set_amol_date(uuid, date),
  public.admin_delete_amol(uuid) to authenticated;
