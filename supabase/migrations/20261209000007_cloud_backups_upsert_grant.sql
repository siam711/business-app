-- অ্যাপ "জমা করো, থাকলে বদলাও" (upsert) পাঠায়; তাতে user_id ঘরেও update অনুমতি লাগে।
-- অন্যের নামে সারি বানানো/সরানো তবুও আটকায়, কারণ RLS-এ user_id = auth.uid() শর্ত আছে।
grant update (user_id) on public.cloud_backups to authenticated;
