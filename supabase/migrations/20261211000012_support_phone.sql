-- সাপোর্ট পাতার "হেল্পলাইন" বোতামের নম্বর; মালিক অ্যাডমিন থেকে বসান।
alter table public.app_settings drop constraint app_settings_key_check;
alter table public.app_settings add constraint app_settings_key_check
  check (key in ('bkash_number', 'nagad_number', 'paywall_enforced', 'payment_note', 'support_phone'));
insert into public.app_settings (key, value) values ('support_phone', '')
  on conflict (key) do nothing;
