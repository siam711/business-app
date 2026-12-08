import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/database/database_providers.dart';
import '../data/db_snapshot.dart';
import '../data/supabase_backup_repository.dart';
import '../domain/backup.dart';
import 'backup_service.dart';

final cloudBackupRepositoryProvider = Provider<CloudBackupRepository>(
    (ref) => SupabaseBackupRepository(Supabase.instance.client));

final localSnapshotProvider = Provider<LocalDataSnapshot>(
    (ref) => DbSnapshot(ref.watch(databaseProvider)));

final backupServiceProvider = Provider<BackupService>((ref) => BackupService(
    ref.watch(localSnapshotProvider), ref.watch(cloudBackupRepositoryProvider)));

final cloudBackupInfoProvider = FutureProvider.autoDispose<BackupInfo?>(
    (ref) => ref.watch(cloudBackupRepositoryProvider).fetchInfo());
