insert into public.announcements (title, body, active) values
  ('স্বাগতম', 'ব্যবসার খাতায় স্বাগতম', true),
  ('পুরোনো', null, false);

set role authenticated;
do $$ begin
  assert (select count(*) from public.announcements) = 1, 'inactive visible';
  assert (select title from public.announcements) = 'স্বাগতম', 'wrong notice';
  begin
    insert into public.announcements (title) values ('হ্যাক');
    raise exception 'insert allowed';
  exception when insufficient_privilege then null; end;
  begin
    update public.announcements set title = 'x';
    raise exception 'update allowed';
  exception when insufficient_privilege then null; end;
  begin
    delete from public.announcements;
    raise exception 'delete allowed';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
set role anon;
do $$ begin
  perform 1 from public.announcements;
  raise exception 'anon can read';
exception when insufficient_privilege then null; end $$;
reset role;
select 'ANNOUNCEMENT TESTS PASSED';
