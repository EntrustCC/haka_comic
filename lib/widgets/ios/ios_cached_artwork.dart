import 'package:cached_network_image_ce/cached_network_image.dart'
    show FileInfo;
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/widgets/retry_for_image.dart' show cacheManager;
import 'package:pool/pool.dart';

final _nativeArtworkPool = Pool(6);

/// Use the same proxy-aware cache as UiImage. Only the caller's known model
/// is accepted; native views cannot request arbitrary URLs or file paths.
Future<String?> cachedArtworkPath(ImageDetail? image) async {
  if (image == null || image.path.isEmpty) return null;
  return cachedArtworkPathForUrl(image.url, key: image.cacheKey);
}

Future<String?> cachedArtworkPathForUrl(String url, {String? key}) async {
  return _nativeArtworkPool.withResource(() async {
    try {
      final response = await cacheManager
          .getFileStream(url, key: key)
          .firstWhere((event) => event is FileInfo)
          .timeout(const Duration(seconds: 15));
      return (response as FileInfo).file.path;
    } catch (_) {
      return null;
    }
  });
}
