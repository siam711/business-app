insert into auth.users (id) values
  ('00000000-0000-0000-0000-0000000000a1'), ('00000000-0000-0000-0000-0000000000a2');

set role authenticated;
set test.uid = '00000000-0000-0000-0000-0000000000a1';
insert into public.support_requests (message) values ('সাহায্য চাই');
do $$ begin
  assert (select count(*) from public.support_requests) = 1, 'own not visible';
  begin
    insert into public.support_requests (message) values ('   ');
    raise exception 'blank allowed';
  exception when check_violation then null; end;
  begin
    insert into public.support_requests (message, reply) values ('x', 'নকল উত্তর');
    raise exception 'reply insert allowed';
  exception when insufficient_privilege then null; end;
  begin
    update public.support_requests set reply = 'নিজে উত্তর';
    raise exception 'update allowed';
  exception when insufficient_privilege then null; end;
  begin
    delete from public.support_requests;
    raise exception 'delete allowed';
  exception when insufficient_privilege then null; end;
end $$;

set test.uid = '00000000-0000-0000-0000-0000000000a2';
do $$ begin
  assert (select count(*) from public.support_requests) = 0, 'other user sees message';
end $$;
reset role;
set role anon;
do $$ begin
  perform 1 from public.support_requests;
  raise exception 'anon can read';
exception when insufficient_privilege then null; end $$;
reset role;
select 'SUPPORT TESTS PASSED';
