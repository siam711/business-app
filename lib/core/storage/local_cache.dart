import 'dart:io';

/// অফলাইনে অ্যাপ খুলতে লাগে এমন ছোট তথ্য (লগইনের আইডি, ব্যবসার নাম) ফোনে রাখে।
/// পাসওয়ার্ড বা গোপন চাবি এখানে রাখা হয় না।
class LocalCache {
  LocalCache._();

  static Directory? _dir;

  /// অ্যাপ চালুর সময় একবার ডাকতে হবে। না ডাকলে (টেস্টে) কিছুই সংরক্ষণ হয় না।
  static void init(Directory dir) {
    _dir = dir;
    try {
      dir.createSync(recursive: true);
    } catch (_) {}
  }

  static void reset() => _dir = null;

  static File? _file(String name) =>
      _dir == null ? null : File('${_dir!.path}/cache_$name.json');

  static String? read(String name) {
    try {
      final f = _file(name);
      if (f == null || !f.existsSync()) return null;
      return f.readAsStringSync();
    } catch (_) {
      return null;
    }
  }

  static void write(String name, String value) {
    try {
      _file(name)?.writeAsStringSync(value, flush: true);
    } catch (_) {}
  }

  static void delete(String name) {
    try {
      final f = _file(name);
      if (f != null && f.existsSync()) f.deleteSync();
    } catch (_) {}
  }
}
