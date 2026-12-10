-- পুশ: টোকেন নিবন্ধন, ব্যক্তিগত বার্তা, প্রবেশাধিকার
insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-0000000000a1', 'admin@t.com'),
  ('00000000-0000-0000-0000-0000000000b1', 'u1@t.com'),
  ('00000000-0000-0000-0000-0000000000b2', 'u2@t.com');
insert into public.app_admins (user_id) values ('00000000-0000-0000-0000-0000000000a1');

set role authenticated;

-- u1 টোকেন নিবন্ধন করে
set test.uid = '00000000-0000-0000-0000-0000000000b1';
select public.register_device_token('tokenAAAAAAAAAAAAAAAAAAAAAAAA');

-- গ্রাহক টোকেন টেবিল সরাসরি পড়তে বা লিখতে পারে না
do $$ declare f text; begin
  foreach f in array array[
    'select * from public.device_tokens',
    'insert into public.device_tokens values (''xxxxxxxxxxxxxxxxxxxxxxxxxxxx'', auth.uid(), now())',
    'insert into public.user_messages (user_id, title) values (auth.uid(), ''x'')',
    'select public.admin_send_message(auth.uid(), ''হ্যালো'', ''x'')'] loop
    begin execute f; raise exception 'allowed: %', f;
    exception when insufficient_privilege then null; end;
  end loop;
end $$;

-- একই ফোনে u2 লগইন করলে টোকেন u2-র হয়
set test.uid = '00000000-0000-0000-0000-0000000000b2';
select public.register_device_token('tokenAAAAAAAAAAAAAAAAAAAAAAAA');
-- u1 অন্যের টোকেন মুছতে পারে না
set test.uid = '00000000-0000-0000-0000-0000000000b1';
select public.unregister_device_token('tokenAAAAAAAAAAAAAAAAAAAAAAAA');
reset role;
do $$ begin
  assert (select count(*) from public.device_tokens) = 1, 'একটাই সারি, অন্যের টোকেন থাকে';
  assert (select user_id from public.device_tokens) = '00000000-0000-0000-0000-0000000000b2', 'টোকেন u2-র';
end $$;

-- u2 নিজের টোকেন মুছে
set role authenticated;
set test.uid = '00000000-0000-0000-0000-0000000000b2';
select public.unregister_device_token('tokenAAAAAAAAAAAAAAAAAAAAAAAA');
reset role;
do $$ begin assert (select count(*) from public.device_tokens) = 0, 'টোকেন মুছেছে'; end $$;

-- অ্যাডমিন u1-কে বার্তা পাঠায়; ভুল তথ্য আটকায়
set role authenticated;
set test.uid = '00000000-0000-0000-0000-0000000000a1';
select public.admin_send_message('00000000-0000-0000-0000-0000000000b1', 'হ্যালো', 'বিস্তারিত');
do $$ begin
  begin perform public.admin_send_message('00000000-0000-0000-0000-0000000000b1', '   ', 'x');
    raise exception 'খালি শিরোনাম'; exception when invalid_parameter_value then null; end;
  begin perform public.admin_send_message('00000000-0000-0000-0000-00000000ffff', 'নাম', 'x');
    raise exception 'অচেনা গ্রাহক'; exception when no_data_found then null; end;
end $$;

-- u1 শুধু নিজের বার্তা দেখে, u2 কিছু দেখে না
set test.uid = '00000000-0000-0000-0000-0000000000b1';
do $$ begin assert (select count(*) from public.user_messages) = 1, 'u1 একটা দেখে'; end $$;
set test.uid = '00000000-0000-0000-0000-0000000000b2';
do $$ begin assert (select count(*) from public.user_messages) = 0, 'u2 কিছু দেখে না'; end $$;
reset role;
