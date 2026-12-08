import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_colors.dart';
import 'document_export.dart';

/// নথির প্রিভিউ; নিচের বোতামে ছবি বা PDF হিসেবে শেয়ার।
class DocumentPreviewScreen extends ConsumerStatefulWidget {
  const DocumentPreviewScreen({
    super.key,
    required this.title,
    required this.document,
    required this.docWidth,
    required this.fileBase,
    this.allowPdf = false,
  });

  final String title;
  final Widget document;
  final double docWidth;

  /// ফাইলের নাম (এক্সটেনশন ছাড়া); শুধু ইংরেজি অক্ষর, অঙ্ক, - ও _।
  final String fileBase;
  final bool allowPdf;

  @override
  ConsumerState<DocumentPreviewScreen> createState() =>
      _DocumentPreviewScreenState();
}

class _DocumentPreviewScreenState extends ConsumerState<DocumentPreviewScreen> {
  final _key = GlobalKey();
  bool _busy = false;
  String? _error;

  Future<void> _share({required bool pdf}) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final png = await capturePng(_key, pixelRatio: 3);
      final Uint8List bytes;
      if (pdf) {
        bytes = await buildPdf(await splitToA4Pages(png));
      } else {
        bytes = png;
      }
      final ok = await ref.read(fileSharerProvider)(
        bytes,
        '${widget.fileBase}.${pdf ? 'pdf' : 'png'}',
        pdf ? 'application/pdf' : 'image/png',
      );
      if (!ok && mounted) {
        setState(() => _error = 'শেয়ার মেনু খোলা যায়নি।');
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'ফাইল তৈরি করা যায়নি। আবার চেষ্টা করুন।');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.topCenter,
                  child: RepaintBoundary(
                    key: _key,
                    child: Container(
                      width: widget.docWidth,
                      color: Colors.white,
                      child: DefaultTextStyle(
                        style: const TextStyle(color: Colors.black, fontSize: 14),
                        child: widget.document,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(_error!,
                            style: const TextStyle(color: AppColors.warning)),
                      ),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _busy ? null : () => _share(pdf: false),
                            icon: const Icon(Icons.image_outlined),
                            label: const Text('ছবি শেয়ার'),
                          ),
                        ),
                        if (widget.allowPdf) ...[
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _busy ? null : () => _share(pdf: true),
                              icon: const Icon(Icons.picture_as_pdf_outlined),
                              label: const Text('PDF শেয়ার'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}
