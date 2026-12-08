insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-0000000000d1', 'owner@example.com'),
  ('00000000-0000-0000-0000-0000000000d2', 'user@example.com');
insert into public.app_admins (user_id) values ('00000000-0000-0000-0000-0000000000d1');

set role authenticated;
set test.uid = '00000000-0000-0000-0000-0000000000d2';
do $$ begin
  begin perform public.admin_add_banner('a.jpg', null, null);
    raise exception 'user added banner'; exception when insufficient_privilege then null; end;
  begin perform public.admin_banners();
    raise exception 'user listed banners'; exception when insufficient_privilege then null; end;
  begin perform public.admin_delete_banner(gen_random_uuid());
    raise exception 'user deleted banner'; exception when insufficient_privilege then null; end;
  begin insert into storage.objects (bucket_id, name) values ('banners', 'x.jpg');
    raise exception 'user uploaded'; exception when insufficient_privilege or others then
      if sqlerrm like 'user uploaded' then raise; end if; end;
  begin insert into public.banners (image_path) values ('x.jpg');
    raise exception 'direct insert'; exception when insufficient_privilege then null; end;
end $$;

set test.uid = '00000000-0000-0000-0000-0000000000d1';
insert into storage.objects (bucket_id, name) values ('banners', 'one.jpg');
do $$
declare a uuid; b uuid; c uuid; p text;
begin
  perform public.admin_add_banner('one.jpg', 'বিকাশ অফার', 'https://example.com/a');
  perform public.admin_add_banner('two.jpg', null, null);
  perform public.admin_add_banner('three.png', '  ', '');
  assert (select count(*) from public.admin_banners()) = 3, 'three';
  select id into a from public.admin_banners() where image_path = 'one.jpg';
  select id into b from public.admin_banners() where image_path = 'two.jpg';
  select id into c from public.admin_banners() where image_path = 'three.png';
  assert (select array_agg(image_path order by sort_order) from public.admin_banners())
    = array['one.jpg','two.jpg','three.png'], 'order';
  perform public.admin_move_banner(c, true);
  assert (select array_agg(image_path order by sort_order) from public.admin_banners())
    = array['one.jpg','three.png','two.jpg'], 'move up';
  perform public.admin_move_banner(c, false);
  assert (select array_agg(image_path order by sort_order) from public.admin_banners())
    = array['one.jpg','two.jpg','three.png'], 'move down';
  perform public.admin_move_banner(a, true); -- সবার উপরে, কিছু বদলায় না
  assert (select image_path from public.admin_banners() limit 1) = 'one.jpg', 'top stays';
  assert (select link_url from public.admin_banners() where id = c) is null, 'blank link null';
  begin perform public.admin_add_banner('bad/path.jpg', null, null);
    raise exception 'slash allowed'; exception when check_violation then null; end;
  begin perform public.admin_add_banner('ok.jpg', null, 'http://insecure.com');
    raise exception 'http link allowed'; exception when check_violation then null; end;
  begin perform public.admin_add_banner('ok.jpg', null, 'javascript:alert(1)');
    raise exception 'js link allowed'; exception when check_violation then null; end;
  perform public.admin_set_banner_active(b, false);
  p := public.admin_delete_banner(c);
  assert p = 'three.png', 'delete returns path';
  assert (select count(*) from public.admin_banners()) = 2, 'after delete';
end $$;

-- সাধারণ ব্যবহারকারী শুধু চালু ব্যানার দেখে
set test.uid = '00000000-0000-0000-0000-0000000000d2';
do $$ begin
  assert (select count(*) from public.banners) = 1, 'user should see only active one';
  assert (select image_path from public.banners) = 'one.jpg', 'wrong banner visible';
end $$;
