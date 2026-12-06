-- অ্যাকাউন্ট খোলা: প্রোফাইল নিজে তৈরি হয়
insert into auth.users (id, raw_user_meta_data) values
 ('00000000-0000-0000-0000-0000000000c1', '{"full_name":"করিম","phone":"01712345678"}'),
 ('00000000-0000-0000-0000-0000000000c2', '{"full_name":"রহিম","phone":"01812345678"}');

do $$ begin
  assert (select count(*) from public.profiles) = 2, 'profiles not created';
  -- একই নম্বরে দ্বিতীয় অ্যাকাউন্ট নয়
  begin
    insert into auth.users (id, raw_user_meta_data) values
      ('00000000-0000-0000-0000-0000000000c3', '{"full_name":"x","phone":"01712345678"}');
    raise exception 'duplicate phone allowed';
  exception when unique_violation then null; end;
  -- ভুল নম্বর নয়
  begin
    insert into auth.users (id, raw_user_meta_data) values
      ('00000000-0000-0000-0000-0000000000c4', '{"full_name":"x","phone":"123"}');
    raise exception 'bad phone allowed';
  exception when check_violation then null; end;
end $$;

set role authenticated;
set test.uid = '00000000-0000-0000-0000-0000000000c1';
do $$
declare n int;
begin
  assert (select count(*) from public.profiles) = 1, 'sees others';
  assert (select full_name from public.profiles) = 'করিম', 'wrong profile';
  update public.profiles set full_name = 'করিম উদ্দিন';
  begin
    update public.profiles set phone = '01999999999';
    raise exception 'phone change allowed';
  exception when insufficient_privilege then null; end;
  begin
    insert into public.profiles (id, full_name, phone)
      values (gen_random_uuid(), 'x', '01711111111');
    raise exception 'direct insert allowed';
  exception when insufficient_privilege then null; end;
  begin
    delete from public.profiles;
    raise exception 'delete allowed';
  exception when insufficient_privilege then null; end;
  -- অন্যের প্রোফাইল বদলানো যায় না
  set local test.uid = '00000000-0000-0000-0000-0000000000c2';
  update public.profiles set full_name = 'রহিম আলী';
end $$;
reset role;
do $$ begin
  assert (select full_name from public.profiles where phone='01712345678') = 'করিম উদ্দিন', 'own update lost';
  assert (select full_name from public.profiles where phone='01812345678') = 'রহিম আলী', 'own update lost 2';
end $$;
set role anon;
do $$ begin
  perform 1 from public.profiles;
  raise exception 'anon can read';
exception when insufficient_privilege then null; end $$;
reset role;
select 'PROFILE TESTS PASSED';
