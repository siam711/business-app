insert into auth.users (id) values
  ('00000000-0000-0000-0000-0000000000b1'), ('00000000-0000-0000-0000-0000000000b2');

set role authenticated;
set test.uid = '00000000-0000-0000-0000-0000000000b1';
insert into public.cloud_backups (payload, row_count, schema_version, size_bytes)
  values ('abc', 3, 5, 3);
do $$ begin
  assert (select payload from public.cloud_backups) = 'abc', 'own read failed';
  -- বদলানো যায় না, মোছা যায় না
  begin
    update public.cloud_backups set payload = 'hacked';
    raise exception 'update allowed';
  exception when insufficient_privilege then null; end;
  begin
    delete from public.cloud_backups;
    raise exception 'delete allowed';
  exception when insufficient_privilege then null; end;
  -- খালি লেখা চলে না
  begin
    insert into public.cloud_backups (payload, row_count, schema_version, size_bytes)
      values ('', 1, 5, 0);
    raise exception 'empty payload allowed';
  exception when check_violation then null; end;
  -- অন্যের নামে ঢোকানো যায় না
  begin
    insert into public.cloud_backups (user_id, payload, row_count, schema_version, size_bytes)
      values ('00000000-0000-0000-0000-0000000000b2', 'x', 1, 5, 1);
    raise exception 'insert for other user allowed';
  exception when insufficient_privilege then null; end;
end $$;

-- শেষ ৩টি রাখে: ৫টি দিলে সবচেয়ে নতুন ৩টি থাকে
insert into public.cloud_backups (payload, row_count, schema_version, size_bytes) values ('v2', 4, 5, 2);
insert into public.cloud_backups (payload, row_count, schema_version, size_bytes) values ('v3', 5, 5, 2);
insert into public.cloud_backups (payload, row_count, schema_version, size_bytes) values ('v4', 6, 5, 2);
insert into public.cloud_backups (payload, row_count, schema_version, size_bytes) values ('v5', 7, 5, 2);
do $$ begin
  assert (select count(*) from public.cloud_backups) = 3, 'keep3 failed';
  assert not exists (select 1 from public.cloud_backups where payload in ('abc', 'v2')), 'old ones kept';
  assert (select payload from public.cloud_backups order by created_at desc, id desc limit 1) = 'v5', 'latest missing';
end $$;

-- অন্য ব্যবহারকারী কিছু দেখে না; তার সংস্করণ আলাদা গোনা হয়
set test.uid = '00000000-0000-0000-0000-0000000000b2';
do $$ begin
  assert (select count(*) from public.cloud_backups) = 0, 'other user sees backup';
  insert into public.cloud_backups (payload, row_count, schema_version, size_bytes) values ('mine', 1, 5, 4);
  assert (select count(*) from public.cloud_backups) = 1, 'own count wrong';
end $$;
set test.uid = '00000000-0000-0000-0000-0000000000b1';
do $$ begin
  assert (select count(*) from public.cloud_backups) = 3, 'other user changed my backups';
end $$;

-- সাবস্ক্রিপশন ছাড়া (পেওয়াল চালু থাকলেও) ব্যাকআপ নেওয়া যায়: ফ্রি
reset role;
update public.app_settings set value = 'true' where key = 'paywall_enforced';
set role authenticated;
set test.uid = '00000000-0000-0000-0000-0000000000b2';
insert into public.cloud_backups (payload, row_count, schema_version, size_bytes) values ('free', 1, 5, 4);

-- ছবি
do $$ begin
  insert into public.cloud_photos (name, data) values ('a1.jpg', 'QUJD');
  assert (select count(*) from public.cloud_photos) = 1, 'photo insert';
  begin
    insert into public.cloud_photos (name, data) values ('a1.jpg', 'ZZZ');
    raise exception 'duplicate photo allowed';
  exception when unique_violation then null; end;
  begin
    insert into public.cloud_photos (name, data) values ('../x', 'QQ');
    raise exception 'bad name allowed';
  exception when check_violation then null; end;
  begin
    insert into public.cloud_photos (name, data) values ('e.jpg', '');
    raise exception 'empty photo allowed';
  exception when check_violation then null; end;
  begin
    update public.cloud_photos set data = 'x';
    raise exception 'photo update allowed';
  exception when insufficient_privilege then null; end;
  begin
    delete from public.cloud_photos;
    raise exception 'photo delete allowed';
  exception when insufficient_privilege then null; end;
  begin
    insert into public.cloud_photos (user_id, name, data)
      values ('00000000-0000-0000-0000-0000000000b1', 'o.jpg', 'QQ');
    raise exception 'photo for other user allowed';
  exception when insufficient_privilege then null; end;
end $$;
set test.uid = '00000000-0000-0000-0000-0000000000b1';
do $$ begin
  assert (select count(*) from public.cloud_photos) = 0, 'other user sees photos';
end $$;

-- ৫০০টির সীমা
set test.uid = '00000000-0000-0000-0000-0000000000b2';
do $$ begin
  for i in 2..500 loop
    insert into public.cloud_photos (name, data) values ('p' || i || '.jpg', 'QQ');
  end loop;
  begin
    insert into public.cloud_photos (name, data) values ('over.jpg', 'QQ');
    raise exception 'photo limit not enforced';
  exception when sqlstate '54000' then null; end;
end $$;
