#!/usr/bin/env bash
# প্রতিটি পরীক্ষা নতুন, খালি ডেটাবেজে চলে। ব্যবহার: PSQL_ARGS="-h localhost -U postgres" ./run_all.sh
set -euo pipefail
cd "$(dirname "$0")/../.."
ARGS=${PSQL_ARGS:-}
for t in supabase/tests/*_test.sql; do
  db="t_$(basename "$t" .sql)"
  psql $ARGS -q -d postgres -c "drop database if exists $db" -c "create database $db"
  P="psql $ARGS -v ON_ERROR_STOP=1 -q -d $db"
  $P -f supabase/tests/stub_auth.sql
  for m in supabase/migrations/*.sql; do $P -f "$m"; done
  echo "== $t"; $P -f "$t"
done
