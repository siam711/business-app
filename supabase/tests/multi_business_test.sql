insert into auth.users values
 ('00000000-0000-0000-0000-00000000000a'),('00000000-0000-0000-0000-00000000000b');
insert into public.app_admins values ('00000000-0000-0000-0000-00000000000b');

set role authenticated;
set test.uid = '00000000-0000-0000-0000-00000000000a';

-- ৫টি পর্যন্ত চলে, ৬ষ্ঠটি নয়
do $$
declare i int;
begin
  for i in 1..5 loop
    insert into public.businesses (owner_name, name, business_type)
      values ('আলী', 'দোকান ' || i, 'retail');
  end loop;
  begin
    insert into public.businesses (owner_name, name, business_type)
      values ('আলী', 'ষষ্ঠ', 'retail');
    raise exception 'sixth allowed';
  exception when sqlstate '54000' then null; end;
  assert (select count(*) from public.businesses) = 5, 'count';
end $$;

-- অন্যজনের সীমা আলাদা, আর সে অন্যের ব্যবসা দেখে না
set test.uid = '00000000-0000-0000-0000-00000000000b';
do $$ begin
  insert into public.businesses (owner_name, name, business_type)
    values ('করিম', 'করিমের', 'grocery');
  assert (select count(*) from public.businesses) = 1, 'B sees others';
end $$;

-- নিজের ব্যবসার নাম/ঠিকানা বদলানো যায়
update public.businesses set name = 'নতুন নাম', address = 'ঢাকা';
do $$ begin
  assert (select name from public.businesses) = 'নতুন নাম', 'rename';
end $$;

-- অ্যাডমিনের গ্রাহক তালিকায় প্রতি গ্রাহকের একটাই সারি
do $$ begin
  assert (select count(*) from public.admin_users()) = 2, 'admin_users duplicated';
  assert (select count(*) from public.admin_users() where id = '00000000-0000-0000-0000-00000000000a') = 1, 'A rows';
end $$;
reset role;
select 'MULTI BUSINESS TESTS PASSED';
