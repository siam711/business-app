import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../reminders/application/reminder_providers.dart';
import '../domain/app_banner.dart';

/// নিজে নিজে স্লাইড হওয়া ব্যানার; চাপলে লিংক থাকলে খোলে।
class BannerCarousel extends ConsumerStatefulWidget {
  const BannerCarousel({
    super.key,
    required this.banners,
    this.interval = const Duration(seconds: 4),
  });
  final List<AppBanner> banners;
  final Duration interval;

  @override
  ConsumerState<BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends ConsumerState<BannerCarousel> {
  final _pc = PageController();
  Timer? _timer;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(BannerCarousel old) {
    super.didUpdateWidget(old);
    if (old.banners.length != widget.banners.length) {
      _page = 0;
      if (_pc.hasClients) _pc.jumpToPage(0);
      _start();
    }
  }

  void _start() {
    _timer?.cancel();
    if (widget.banners.length < 2) return;
    _timer = Timer.periodic(widget.interval, (_) {
      if (!mounted || !_pc.hasClients) return;
      final next = (_page + 1) % widget.banners.length;
      _pc.animateToPage(next,
          duration: const Duration(milliseconds: 400), curve: Curves.easeInOut);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pc.dispose();
    super.dispose();
  }

  Future<void> _open(AppBanner b) async {
    final link = b.linkUrl;
    if (link == null) return;
    final uri = Uri.tryParse(link);
    if (uri == null || uri.scheme != 'https') return;
    await ref.read(urlOpenerProvider)(uri);
  }

  @override
  Widget build(BuildContext context) {
    final banners = widget.banners;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AspectRatio(
          aspectRatio: 8 / 3,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: PageView.builder(
              controller: _pc,
              itemCount: banners.length,
              onPageChanged: (i) {
                setState(() => _page = i);
                _start(); // হাতে স্লাইড করলে সময় নতুন করে গোনা শুরু
              },
              itemBuilder: (_, i) {
                final b = banners[i];
                return GestureDetector(
                  onTap: () => _open(b),
                  child: Image.network(
                    b.imageUrl,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    semanticLabel: b.title,
                    loadingBuilder: (_, child, p) => p == null
                        ? child
                        : const ColoredBox(
                            color: AppColors.primarySoft,
                            child: Center(
                                child: SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2)))),
                    errorBuilder: (_, __, ___) => const ColoredBox(
                      color: AppColors.primarySoft,
                      child: Center(
                          child: Icon(Icons.image_not_supported_outlined,
                              color: AppColors.secondaryText)),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        if (banners.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < banners.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _page ? 16 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: i == _page ? AppColors.primary : AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
