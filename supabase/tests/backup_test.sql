insert into auth.users (id) values
  ('00000000-0000-0000-0000-0000000000b1'), ('00000000-0000-0000-0000-0000000000b2');

set role authenticated;
set test.uid = '00000000-0000-0000-0000-0000000000b1';
insert into public.cloud_backups (payload, row_count, schema_version, size_bytes)
  values ('abc', 3, 5, 3);
update public.cloud_backups set payload = 'abcd', size_bytes = 4;
do $$ begin
  assert (select payload from public.cloud_backups) = 'abcd', 'own update failed';
  begin
    insert into public.cloud_backups (payload, row_count, schema_version, size_bytes)
      values ('x', 1, 5, 1);
    raise exception 'second row for same user allowed';
  exception when unique_violation then null; end;
  begin
    insert into public.cloud_backups (user_id, payload, row_count, schema_version, size_bytes)
      values ('00000000-0000-0000-0000-0000000000b2', 'x', 1, 5, 1);
    raise exception 'insert for other user allowed';
  exception when insufficient_privilege or unique_violation then null; end;
  begin
    delete from public.cloud_backups;
    raise exception 'delete allowed';
  exception when insufficient_privilege then null; end;
  begin
    update public.cloud_backups set payload = '';
    raise exception 'empty payload allowed';
  exception when check_violation then null; end;
end $$;

set test.uid = '00000000-0000-0000-0000-0000000000b2';
do $$ begin
  assert (select count(*) from public.cloud_backups) = 0, 'other user sees backup';
  update public.cloud_backups set payload = 'hacked';
end $$;
set test.uid = '00000000-0000-0000-0000-0000000000b1';
do $$ begin
  assert (select payload from public.cloud_backups) = 'abcd', 'other user changed backup';
end $$;

-- অ্যাপ যেভাবে পাঠায় (upsert): নিজের সারি বদলায়; অন্যের নামে বা অন্যের সারিতে পারে না
set test.uid = '00000000-0000-0000-0000-0000000000b1';
insert into public.cloud_backups (user_id, payload, row_count, schema_version, size_bytes, created_at)
  values ('00000000-0000-0000-0000-0000000000b1', 'upserted', 2, 5, 8, now())
  on conflict (user_id) do update set user_id = excluded.user_id, payload = excluded.payload,
    row_count = excluded.row_count, schema_version = excluded.schema_version,
    size_bytes = excluded.size_bytes, created_at = excluded.created_at;
do $$ begin
  assert (select payload from public.cloud_backups) = 'upserted', 'upsert failed';
  begin
    update public.cloud_backups set user_id = '00000000-0000-0000-0000-0000000000b2';
    raise exception 'moved row to other user';
  exception when insufficient_privilege or check_violation then null; end;
  begin
    insert into public.cloud_backups (user_id, payload, row_count, schema_version, size_bytes)
      values ('00000000-0000-0000-0000-0000000000b2', 'x', 1, 5, 1)
      on conflict (user_id) do update set payload = excluded.payload;
    raise exception 'upsert for other user allowed';
  exception when insufficient_privilege or check_violation then null; end;
end $$;
