insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-0000000000d1', 'owner@example.com'),
  ('00000000-0000-0000-0000-0000000000d2', 'user@example.com');
insert into public.app_admins (user_id) values ('00000000-0000-0000-0000-0000000000d1');

set role authenticated;
set test.uid = '00000000-0000-0000-0000-0000000000d2';
do $$ begin
  begin perform public.admin_save_amol(null, 'দোয়া', 't', null, null, 'm', 's', null);
    raise exception 'user saved'; exception when insufficient_privilege then null; end;
  begin perform public.admin_amols();
    raise exception 'user listed'; exception when insufficient_privilege then null; end;
  begin perform public.admin_delete_amol(gen_random_uuid());
    raise exception 'user deleted'; exception when insufficient_privilege then null; end;
  begin perform public.admin_set_amol_date(gen_random_uuid(), current_date);
    raise exception 'user dated'; exception when insufficient_privilege then null; end;
  begin insert into public.amols (title, meaning, source) values ('t', 'm', 's');
    raise exception 'direct insert'; exception when insufficient_privilege then null; end;
end $$;

set test.uid = '00000000-0000-0000-0000-0000000000d1';
do $$
declare a uuid; b uuid;
begin
  a := public.admin_save_amol(null, 'দোয়া', ' প্রথম ', 'عربي', 'বাংলা', 'অর্থ', 'বুখারি', '');
  b := public.admin_save_amol(null, 'হাদিস', 'দ্বিতীয়', '', null, 'অর্থ ২', 'মুসলিম', 'সকালে');
  assert (select count(*) from public.admin_amols()) = 2, 'two';
  assert (select title from public.admin_amols() where id = a) = 'প্রথম', 'trimmed';
  assert (select arabic from public.admin_amols() where id = b) is null, 'blank arabic null';
  assert (select when_text from public.admin_amols() where id = a) is null, 'blank when null';
  perform public.admin_save_amol(b, 'হাদিস', 'দ্বিতীয় বদল', null, null, 'অর্থ ২', 'মুসলিম', null);
  assert (select title from public.admin_amols() where id = b) = 'দ্বিতীয় বদল', 'edited';
  perform public.admin_set_amol_date(a, date '2026-12-20');
  perform public.admin_set_amol_date(b, date '2026-12-20');
  assert (select show_on from public.admin_amols() where id = a) is null, 'old date cleared';
  assert (select show_on from public.admin_amols() where id = b) = date '2026-12-20', 'new date';
  perform public.admin_set_amol_date(b, null);
  assert (select show_on from public.admin_amols() where id = b) is null, 'date cleared';
  begin perform public.admin_save_amol(null, 'দোয়া', '', null, null, 'm', 's', null);
    raise exception 'empty title'; exception when check_violation then null; end;
  begin perform public.admin_save_amol(null, 'দোয়া', 't', null, null, '', 's', null);
    raise exception 'empty meaning'; exception when check_violation then null; end;
  perform public.admin_set_amol_active(b, false);
end $$;

set test.uid = '00000000-0000-0000-0000-0000000000d2';
do $$ begin
  assert (select count(*) from public.amols) = 1, 'user sees only active';
end $$;

set test.uid = '00000000-0000-0000-0000-0000000000d1';
do $$
declare a uuid;
begin
  select id into a from public.admin_amols() where title = 'প্রথম';
  perform public.admin_delete_amol(a);
  assert (select count(*) from public.admin_amols()) = 1, 'deleted';
end $$;
