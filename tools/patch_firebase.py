"""CI-তে তৈরি android প্রজেক্টে Firebase (পুশ নোটিফিকেশন) বসায়।
android_config/google-services.json না থাকলে Firebase ছাড়াই বিল্ড হয় (অ্যাপ চলে, পুশ আসে না)।"""
import os
import re
import shutil

app = 'android/app/build.gradle.kts'
s = open(app).read()
# Firebase-এর জন্য minSdk ২৩
s, n = re.subn(r'minSdk\s*=\s*flutter\.minSdkVersion', 'minSdk = 23', s)
print('minSdk বদল:', n)
open(app, 'w').write(s)

src = 'android_config/google-services.json'
if not os.path.exists(src):
    print('google-services.json নেই: Firebase বসানো হলো না')
    raise SystemExit(0)

shutil.copy(src, 'android/app/google-services.json')

st = 'android/settings.gradle.kts'
t = open(st).read()
assert 'org.jetbrains.kotlin.android' in t, 'settings-এ kotlin plugin পাওয়া যায়নি'
t = re.sub(r'(\n\s*id\("org\.jetbrains\.kotlin\.android"\)[^\n]*\n)',
           r'\1    id("com.google.gms.google-services") version "4.4.2" apply false\n', t, count=1)
assert 'com.google.gms.google-services' in t, 'settings বদল ব্যর্থ'
open(st, 'w').write(t)

s = open(app).read()
s, n = re.subn(r'(\n\s*id\("com\.android\.application"\)[^\n]*\n)',
               r'\1    id("com.google.gms.google-services")\n', s, count=1)
assert n == 1, 'app/build.gradle.kts-এ plugin বসানো ব্যর্থ'
open(app, 'w').write(s)
print('Firebase বসানো হয়েছে')
