insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-0000000000e1', 'owner@example.com'),
  ('00000000-0000-0000-0000-0000000000e2', 'user@example.com'),
  ('00000000-0000-0000-0000-0000000000e3', 'other@example.com');
insert into public.app_admins (user_id) values ('00000000-0000-0000-0000-0000000000e1');

set role authenticated;
set test.uid = '00000000-0000-0000-0000-0000000000e2';
do $$
declare plan1 uuid; plan3 uuid; rid uuid; s json; f text;
begin
  select id into plan1 from public.subscription_plans where months = 1;
  select id into plan3 from public.subscription_plans where months = 3;
  assert (select count(*) from public.subscription_plans) = 4, 'user sees plans';
  assert (select price_paisa from public.subscription_plans where months = 1) = 6000, 'price';

  s := public.my_subscription();
  assert (s ->> 'active')::boolean = false and (s ->> 'enforced')::boolean = false, 'initial status';

  -- ভুল তথ্য
  begin perform public.submit_payment_request(plan1, 'bank', '01712345678', 'ABC12345');
    raise exception 'bad method'; exception when check_violation then null; end;
  begin perform public.submit_payment_request(plan1, 'bkash', '12345', 'ABC12345');
    raise exception 'bad sender'; exception when check_violation then null; end;
  begin perform public.submit_payment_request(plan1, 'bkash', '01712345678', 'ab');
    raise exception 'bad trx'; exception when check_violation then null; end;
  begin perform public.submit_payment_request(gen_random_uuid(), 'bkash', '01712345678', 'ABC12345');
    raise exception 'bad plan'; exception when invalid_parameter_value then null; end;

  -- সঠিক অনুরোধ: দাম/মাস সার্ভার থেকে, trx বড় হাতের
  rid := public.submit_payment_request(plan3, 'bkash', '01712345678', ' abc12345 ');
  assert (select amount_paisa from public.payment_requests where id = rid) = 17000, 'amount from plan';
  assert (select months from public.payment_requests where id = rid) = 3, 'months from plan';
  assert (select trx_id from public.payment_requests where id = rid) = 'ABC12345', 'trx upper';
  -- একই ট্রানজ্যাকশন আইডি আবার নয়
  begin perform public.submit_payment_request(plan1, 'bkash', '01712345678', 'ABC12345');
    raise exception 'dup trx'; exception when unique_violation then null; end;
  -- অপেক্ষমাণ সর্বোচ্চ ৩
  perform public.submit_payment_request(plan1, 'nagad', '01712345678', 'NAG000001');
  perform public.submit_payment_request(plan1, 'nagad', '01712345678', 'NAG000002');
  begin perform public.submit_payment_request(plan1, 'nagad', '01712345678', 'NAG000003');
    raise exception 'too many pending'; exception when program_limit_exceeded then null; end;

  -- সরাসরি লেখা বা অন্যের তথ্য বদলানো যায় না
  foreach f in array array[
    'insert into public.subscriptions values (auth.uid(), now() + interval ''10 years'')',
    'update public.payment_requests set status = ''approved''',
    'insert into public.payment_requests (user_id, plan_name, months, amount_paisa, method, sender_number, trx_id) values (auth.uid(), ''x'', 1, 1, ''bkash'', ''01712345678'', ''HACK1234'')',
    'update public.subscription_plans set price_paisa = 1',
    'update public.app_settings set value = ''true''',
    'select public.admin_decide_payment(gen_random_uuid(), true, null)',
    'select public.admin_grant_subscription(auth.uid(), 12)',
    'select * from public.admin_payment_requests(null)',
    'select public.admin_set_setting(''paywall_enforced'', ''true'')',
    'select public.admin_save_plan(null, ''x'', 1, 1, true, 1)'] loop
    begin
      execute f;
      raise exception 'allowed: %', f;
    exception when insufficient_privilege then null; end;
  end loop;
end $$;

-- অন্য ব্যবহারকারী আমার অনুরোধ দেখে না
set test.uid = '00000000-0000-0000-0000-0000000000e3';
do $$ begin
  assert (select count(*) from public.payment_requests) = 0, 'other sees requests';
end $$;

-- অ্যাডমিন: যাচাই ও অনুমোদন
set test.uid = '00000000-0000-0000-0000-0000000000e1';
do $$
declare r1 uuid; r2 uuid; exp1 timestamptz; exp2 timestamptz;
begin
  assert (select count(*) from public.admin_payment_requests('pending')) = 3, 'pending list';
  select id into r1 from public.admin_payment_requests('pending') where trx_id = 'ABC12345';
  select id into r2 from public.admin_payment_requests('pending') where trx_id = 'NAG000001';
  assert (select email from public.admin_payment_requests('pending') where id = r1) = 'user@example.com', 'email';

  perform public.admin_decide_payment(r1, true, null);
  select subscription_expires_at into exp1 from public.admin_users() where email = 'user@example.com';
  assert exp1 > now() + interval '85 days' and exp1 < now() + interval '95 days', '3 months';
  begin perform public.admin_decide_payment(r1, true, null);
    raise exception 'double approve'; exception when invalid_parameter_value then null; end;

  -- দ্বিতীয় অনুমোদনে মেয়াদ জোড়া লাগে (শেষ হওয়ার আগে নবায়ন)
  perform public.admin_decide_payment(r2, true, null);
  select subscription_expires_at into exp2 from public.admin_users() where email = 'user@example.com';
  assert exp2 > exp1 + interval '28 days', 'renewal extends';

  -- বাতিল: কারণসহ, মেয়াদ বাড়ে না
  perform public.admin_decide_payment(
    (select id from public.admin_payment_requests('pending') where trx_id = 'NAG000002'), false, 'টাকা পাইনি');
  assert (select reject_reason from public.admin_payment_requests(null) where trx_id = 'NAG000002') = 'টাকা পাইনি', 'reason';
  assert (select subscription_expires_at from public.admin_users() where email = 'user@example.com') = exp2, 'no change on reject';

  perform public.admin_grant_subscription('00000000-0000-0000-0000-0000000000e3', 2);
  assert (select count(*) from public.admin_users() where subscription_expires_at is not null) = 2, 'grant';
  begin perform public.admin_grant_subscription('00000000-0000-0000-0000-0000000000e3', 0);
    raise exception 'zero months'; exception when invalid_parameter_value then null; end;

  perform public.admin_save_plan(null, 'ঈদ অফার', 2, 9000, true, 9);
  assert (select count(*) from public.admin_plans()) = 5, 'new plan';
  perform public.admin_save_plan((select id from public.admin_plans() where months = 1), '১ মাস', 1, 5000, true, 1);
  assert (select price_paisa from public.admin_plans() where months = 1) = 5000, 'price edit';
  begin perform public.admin_set_setting('hack', 'x');
    raise exception 'unknown setting'; exception when invalid_parameter_value then null; end;
  perform public.admin_set_setting('bkash_number', '01711111111');
  assert (public.my_subscription() ->> 'bkash_number') = '01711111111', 'setting visible';
  assert (public.admin_overview() ->> 'paid')::int = 2, 'paid count';
  assert (public.admin_overview() ->> 'pending_payments')::int = 0, 'pending count';
end $$;

-- সার্ভার-পেওয়াল: চালু হলে ব্যাকআপ শুধু মেয়াদি গ্রাহকের
set test.uid = '00000000-0000-0000-0000-0000000000e1';
select public.admin_set_setting('paywall_enforced', 'true');

set test.uid = '00000000-0000-0000-0000-0000000000e2';  -- মেয়াদি
insert into public.cloud_backups (payload, row_count, schema_version, size_bytes) values ('a', 1, 5, 1);
set test.uid = '00000000-0000-0000-0000-0000000000e3';  -- গ্র্যান্ট পাওয়া, মেয়াদি
insert into public.cloud_backups (payload, row_count, schema_version, size_bytes) values ('b', 1, 5, 1);

reset role;
update public.subscriptions set expires_at = now() - interval '1 day'
  where user_id = '00000000-0000-0000-0000-0000000000e3';
set role authenticated;
set test.uid = '00000000-0000-0000-0000-0000000000e3';  -- মেয়াদ শেষ
do $$ begin
  assert public.can_backup() = false, 'expired can backup';
  begin update public.cloud_backups set payload = 'new';
    raise exception 'expired updated backup'; exception when insufficient_privilege then null; end;
  -- পুরোনো ব্যাকআপ পড়া যায় (ফোন হারালে ফিরে পাওয়ার জন্য)
  assert (select payload from public.cloud_backups) = 'b', 'expired cannot read';
end $$;
set test.uid = '00000000-0000-0000-0000-0000000000e1';  -- অ্যাডমিন নিজেও গ্রাহক নয়
do $$ begin
  begin insert into public.cloud_backups (payload, row_count, schema_version, size_bytes) values ('c', 1, 5, 1);
    raise exception 'unpaid inserted backup'; exception when insufficient_privilege then null; end;
end $$;
