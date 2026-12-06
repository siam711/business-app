insert into auth.users values
 ('00000000-0000-0000-0000-00000000000a'),('00000000-0000-0000-0000-00000000000b');

set role authenticated;
set test.uid = '00000000-0000-0000-0000-00000000000a';
insert into public.businesses (owner_name, name, business_type)
  values ('আলী', 'আলীর দোকান', 'grocery');

-- একই অ্যাকাউন্টে দ্বিতীয় ব্যবসা নিষিদ্ধ
do $$ begin
  begin
    insert into public.businesses (owner_name, name, business_type)
      values ('আলী', 'দ্বিতীয়', 'retail');
    raise exception 'second business allowed';
  exception when unique_violation then null; end;
  begin
    insert into public.businesses (owner_name, name, business_type)
      values ('আলী', 'x', 'invalid');
    raise exception 'bad type allowed';
  exception when check_violation or unique_violation then null; end;
end $$;

set test.uid = '00000000-0000-0000-0000-00000000000b';
do $$
declare n int;
begin
  assert (select count(*) from public.businesses) = 0, 'B can read A';
  update public.businesses set name = 'হ্যাক';
  get diagnostics n = row_count;
  assert n = 0, 'B can update A';
  begin
    insert into public.businesses (owner_id, owner_name, name, business_type)
      values ('00000000-0000-0000-0000-00000000000a','y','y','retail');
    raise exception 'B inserted as A';
  exception when insufficient_privilege or unique_violation then null; end;
  begin
    delete from public.businesses;
    raise exception 'delete allowed';
  exception when insufficient_privilege then null; end;
end $$;

-- A নিজের মালিকানা বদলাতে পারে না
set test.uid = '00000000-0000-0000-0000-00000000000a';
do $$ begin
  begin
    update public.businesses set owner_id = '00000000-0000-0000-0000-00000000000b';
    raise exception 'owner change allowed';
  exception when insufficient_privilege then null; end;
  assert (select name from public.businesses) = 'আলীর দোকান', 'A data lost';
end $$;

reset role; set role anon;
do $$ begin
  perform 1 from public.businesses;
  raise exception 'anon can read';
exception when insufficient_privilege then null; end $$;
reset role;
select 'RLS TESTS PASSED';
