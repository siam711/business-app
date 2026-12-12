import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'core/config/supabase_config.dart';
import 'core/network/timeout_client.dart';
import 'core/storage/local_cache.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final dir = await getApplicationSupportDirectory();
    LocalCache.init(Directory('${dir.path}/khatazo_cache'));
  } catch (_) {}
  try {
    await Firebase.initializeApp(); // কনফিগ না থাকলে ব্যর্থ হয়; অ্যাপ তবু চলে
  } catch (_) {}
  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.publishableKey,
    httpClient: TimeoutClient(),
  );
  runApp(const ProviderScope(child: BusinessApp()));
}
