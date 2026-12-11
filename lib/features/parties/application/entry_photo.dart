import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// ক্যামেরা বা গ্যালারি থেকে ছবি নিয়ে অ্যাপের নিজস্ব জায়গায় কপি করে; পথ ফেরত দেয়।
/// বাতিল করলে null। ছবি শুধু এই ফোনে থাকে, ক্লাউড ব্যাকআপে যায় না।
typedef EntryPhotoPicker = Future<String?> Function(bool camera);

final entryPhotoPickerProvider = Provider<EntryPhotoPicker>((ref) => (camera) async {
      final f = await ImagePicker().pickImage(
        source: camera ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 1280,
        imageQuality: 70,
      );
      if (f == null) return null;
      final base = await getApplicationSupportDirectory();
      final dir = Directory('${base.path}/khatazo_photos');
      await dir.create(recursive: true);
      final dest = '${dir.path}/${const Uuid().v4()}.jpg';
      await File(f.path).copy(dest);
      return dest;
    });
