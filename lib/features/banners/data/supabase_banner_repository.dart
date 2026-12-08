import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/app_banner.dart';

class SupabaseBannerRepository implements BannerRepository {
  SupabaseBannerRepository(this._c);
  final SupabaseClient _c;

  @override
  Future<List<AppBanner>> fetchActive() async {
    final rows = await _c
        .from('banners')
        .select('id,image_path,title,link_url')
        .order('sort_order')
        .order('created_at')
        .limit(8);
    return [
      for (final r in rows)
        AppBanner(
          id: r['id'] as String,
          imageUrl: _c.storage.from('banners').getPublicUrl(r['image_path'] as String),
          title: r['title'] as String?,
          linkUrl: r['link_url'] as String?,
        ),
    ];
  }
}
