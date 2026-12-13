#!/usr/bin/env bash
# প্রতিদিনের সার্ভার-কপি: ডেটাবেজ (public স্কিমা) ডাম্প → এনক্রিপ্ট → যাচাই।
# দরকারি env: DB_URL, BACKUP_PASSPHRASE; আউটপুট ফাইলের পথ OUT (ডিফল্ট: backup.dump.gpg)।
set -euo pipefail
: "${DB_URL:?DB_URL লাগবে}"
: "${BACKUP_PASSPHRASE:?BACKUP_PASSPHRASE লাগবে}"
OUT=${OUT:-backup.dump.gpg}
DUMP=$(mktemp)
trap 'rm -f "$DUMP" "$DUMP.check"' EXIT

pg_dump "$DB_URL" --format=custom --no-owner --no-privileges --schema=public -f "$DUMP"
printf '%s' "$BACKUP_PASSPHRASE" | gpg --batch --yes --pinentry-mode loopback \
  --passphrase-fd 0 --symmetric --cipher-algo AES256 -o "$OUT" "$DUMP"

# যাচাই: খুলে দেখি ফাইলটা আসলে পড়া যায় কিনা, আর ভেতরে ডেটা আছে কিনা
printf '%s' "$BACKUP_PASSPHRASE" | gpg --batch --yes --pinentry-mode loopback \
  --passphrase-fd 0 --decrypt -o "$DUMP.check" "$OUT"
pg_restore --list "$DUMP.check" | grep -q "TABLE DATA public" \
  || { echo "ডাম্পে ডেটা পাওয়া যায়নি"; exit 1; }
echo "ঠিক আছে: $(du -h "$OUT" | cut -f1)"
