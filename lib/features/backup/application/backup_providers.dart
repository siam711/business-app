import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/database/database_providers.dart';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../data/db_snapshot.dart';
import '../data/supabase_backup_repository.dart';
import '../domain/backup.dart';
import 'backup_service.dart';
import 'photo_backup.dart';

final cloudBackupRepositoryProvider = Provider<CloudBackupRepository>(
    (ref) => SupabaseBackupRepository(Supabase.instance.client));

final localSnapshotProvider = Provider<LocalDataSnapshot>(
    (ref) => DbSnapshot(ref.watch(databaseProvider)));

final photoCloudRepositoryProvider = Provider<PhotoCloudRepository>(
    (ref) => SupabasePhotoRepository(Supabase.instance.client));

final photoBackupProvider = Provider<PhotoBackup>((ref) => PhotoBackup(
      ref.watch(databaseProvider),
      ref.watch(photoCloudRepositoryProvider),
      () async {
        final base = await getApplicationSupportDirectory();
        return Directory('${base.path}/khatazo_photos');
      },
    ));

final backupServiceProvider = Provider<BackupService>((ref) => BackupService(
    ref.watch(localSnapshotProvider), ref.watch(cloudBackupRepositoryProvider),
    photos: ref.watch(photoBackupProvider)));

/// ক্লাউডে থাকা সব সংস্করণ (সর্বোচ্চ ৩টি)।
final cloudBackupListProvider = FutureProvider.autoDispose<List<BackupInfo>>(
    (ref) => ref.watch(cloudBackupRepositoryProvider).list());

final cloudBackupInfoProvider = FutureProvider.autoDispose<BackupInfo?>(
    (ref) => ref.watch(cloudBackupRepositoryProvider).fetchInfo());
