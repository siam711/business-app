import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cross_file/cross_file.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

/// স্ক্রিনে আঁকা নথিকে PNG ছবিতে নেয়। লেখা Flutter নিজেই আঁকে, তাই বাংলা যুক্তাক্ষর ঠিক থাকে।
Future<Uint8List> capturePng(GlobalKey key, {double pixelRatio = 3}) async {
  final boundary =
      key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
  if (boundary == null) throw StateError('নথি পাওয়া যায়নি');
  final image = await boundary.toImage(pixelRatio: pixelRatio);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  if (data == null) throw StateError('ছবি তৈরি হয়নি');
  return data.buffer.asUint8List();
}

/// লম্বা ছবিকে A4 অনুপাতের পাতায় ভাগ করে (শেষ পাতা সাদা দিয়ে ভরা)।
Future<List<Uint8List>> splitToA4Pages(Uint8List png) async {
  final codec = await ui.instantiateImageCodec(png);
  final image = (await codec.getNextFrame()).image;
  final w = image.width;
  final h = image.height;
  final pageH = (w * 1.4142).round();
  final pages = <Uint8List>[];
  for (var y = 0; y < h; y += pageH) {
    final sliceH = (h - y) < pageH ? (h - y) : pageH;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, w.toDouble(), pageH.toDouble()),
        ui.Paint()..color = const ui.Color(0xFFFFFFFF));
    canvas.drawImageRect(
      image,
      ui.Rect.fromLTWH(0, y.toDouble(), w.toDouble(), sliceH.toDouble()),
      ui.Rect.fromLTWH(0, 0, w.toDouble(), sliceH.toDouble()),
      ui.Paint(),
    );
    final out = await recorder.endRecording().toImage(w, pageH);
    final data = await out.toByteData(format: ui.ImageByteFormat.png);
    pages.add(data!.buffer.asUint8List());
  }
  return pages;
}

/// প্রতিটি ছবি এক A4 পাতায় বসিয়ে PDF বানায়।
Future<Uint8List> buildPdf(List<Uint8List> pagePngs) async {
  final doc = pw.Document();
  for (final p in pagePngs) {
    final img = pw.MemoryImage(p);
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: pw.EdgeInsets.zero,
      build: (_) => pw.FullPage(
        ignoreMargins: true,
        child: pw.Image(img, fit: pw.BoxFit.fill),
      ),
    ));
  }
  return doc.save();
}

/// ফাইল শেয়ার; শেয়ার মেনু খুলতে না পারলে false।
typedef FileSharer = Future<bool> Function(
    Uint8List bytes, String fileName, String mimeType);

final fileSharerProvider = Provider<FileSharer>((ref) => (bytes, name, mime) async {
      try {
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/$name');
        await file.writeAsBytes(bytes, flush: true);
        final r = await SharePlus.instance.share(
            ShareParams(files: [XFile(file.path, mimeType: mime)]));
        return r.status != ShareResultStatus.unavailable;
      } catch (_) {
        return false;
      }
    });
