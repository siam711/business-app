insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-0000000000c1', 'owner@example.com'),
  ('00000000-0000-0000-0000-0000000000c2', 'user@example.com');
insert into public.app_admins (user_id) values ('00000000-0000-0000-0000-0000000000c1');
insert into public.profiles (id, full_name, phone)
  values ('00000000-0000-0000-0000-0000000000c2', 'রহিম', '01712345678');
insert into public.support_requests (user_id, message)
  values ('00000000-0000-0000-0000-0000000000c2', 'সাহায্য চাই');

set role authenticated;

-- সাধারণ ব্যবহারকারী: কিছুই পারে না
set test.uid = '00000000-0000-0000-0000-0000000000c2';
do $$
declare f text;
begin
  assert public.is_admin() = false, 'user is admin';
  foreach f in array array[
    'select public.admin_overview()', 'select * from public.admin_users()',
    'select * from public.admin_support_list()', 'select * from public.admin_announcements()',
    'select public.admin_add_announcement(''x'', ''y'')',
    'select public.admin_reply_support(gen_random_uuid(), ''x'')',
    'select public.admin_set_announcement_active(gen_random_uuid(), false)'] loop
    begin
      execute f;
      raise exception 'allowed for non-admin: %', f;
    exception when insufficient_privilege then null; end;
  end loop;
  begin
    perform 1 from public.app_admins;
    raise exception 'admin table readable';
  exception when insufficient_privilege then null; end;
  begin
    insert into public.app_admins (user_id) values ('00000000-0000-0000-0000-0000000000c2');
    raise exception 'self-promotion allowed';
  exception when insufficient_privilege then null; end;
end $$;

-- অ্যাডমিন
set test.uid = '00000000-0000-0000-0000-0000000000c1';
do $$
declare sid uuid; nid uuid;
begin
  assert public.is_admin(), 'owner not admin';
  assert (public.admin_overview() ->> 'users')::int = 2, 'user count';
  assert (public.admin_overview() ->> 'open_support')::int = 1, 'open support';
  assert (select count(*) from public.admin_users()) = 2, 'users list';
  assert (select full_name from public.admin_users() where email = 'user@example.com') = 'রহিম', 'profile join';

  select id into sid from public.admin_support_list();
  perform public.admin_reply_support(sid, '  ঠিক করে দিয়েছি  ');
  assert (select reply from public.admin_support_list()) = 'ঠিক করে দিয়েছি', 'reply';
  assert (public.admin_overview() ->> 'open_support')::int = 0, 'open after reply';
  begin
    perform public.admin_reply_support(sid, '   ');
    raise exception 'blank reply allowed';
  exception when invalid_parameter_value then null; end;

  perform public.admin_add_announcement('নতুন সুবিধা', 'ব্যাকআপ এসেছে');
  select id into nid from public.admin_announcements();
  assert (select count(*) from public.announcements) = 1, 'notice added';
  begin
    perform public.admin_add_announcement('  ', 'x');
    raise exception 'blank title allowed';
  exception when invalid_parameter_value then null; end;
  perform public.admin_set_announcement_active(nid, false);
  assert (select active from public.admin_announcements()) = false, 'deactivate';
end $$;

-- বন্ধ নোটিশ সাধারণ ব্যবহারকারী দেখে না; চালু নোটিশ দেখে
set test.uid = '00000000-0000-0000-0000-0000000000c2';
do $$ begin
  assert (select count(*) from public.announcements) = 0, 'inactive notice visible';
end $$;
