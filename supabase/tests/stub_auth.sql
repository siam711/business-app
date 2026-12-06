-- শুধু স্থানীয় পরীক্ষার জন্য Supabase auth-এর সরল নকল
create role anon; create role authenticated;
create schema auth;
create table auth.users (id uuid primary key);
create function auth.uid() returns uuid language sql stable as
  $$ select nullif(current_setting('test.uid', true), '')::uuid $$;
grant usage on schema auth, public to anon, authenticated;
grant select on auth.users to authenticated;
