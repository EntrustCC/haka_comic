import 'dart:async';
import 'dart:io';

import 'package:cached_network_image_ce/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:haka_comic/views/reader/state/comic_state.dart';
import 'package:haka_comic/widgets/retry_for_image.dart';

/// 图片预加载控制器
class ImagePreloadController<T> {
  ImagePreloadController({
    required this.context,
    required this.items,
    required this.urlResolver,
    required this.type,
    this.cacheKeyResolver,
    this._maxPreloadCount = 4,
    this.keepWindow = 10,
    this.debounceDuration = const Duration(milliseconds: 50),
    this.cacheWidth,
  });

  final BuildContext context;
  List<T> items;
  final String Function(T item) urlResolver;
  final String? Function(T item)? cacheKeyResolver;
  final ReaderType type;

  /// 单次最大预加载数量
  int _maxPreloadCount;
  int get maxPreloadCount => _maxPreloadCount;
  set maxPreloadCount(int value) {
    if (_maxPreloadCount == value) return;
    _maxPreloadCount = value;
    _schedulePreload();
  }

  /// 预加载索引保留窗口（前后）
  final int keepWindow;

  /// 防抖时长
  final Duration debounceDuration;

  /// 解码宽度（物理像素）。与显示端保持一致可共享 ImageCache 条目。
  /// 为 null 时不做尺寸限制（即使用原始分辨率解码）。
  int? cacheWidth;

  Timer? _debounceTimer;

  int _generation = 0;

  /// 已预加载索引集合
  final Set<(int, int)> _preloaded = {};

  ({int first, int last})? _visible;
  bool _backward = false;
  bool _active = true;

  void onAnchorChanged(List<int> indexes) {
    if (indexes.isEmpty) return;
    final next = (first: indexes.first, last: indexes.last);
    final previous = _visible;
    // 条漫滚动时每帧都可能报告同一组页码，不能因此重置方向和防抖计时。
    if (next == previous) return;
    _backward =
        previous != null &&
        (next.first < previous.first ||
            (next.first == previous.first && next.last < previous.last));
    _visible = next;
    _schedulePreload();
  }

  void setActive(bool active) {
    if (_active == active) return;
    _active = active;
    _schedulePreload();
  }

  void _schedulePreload() {
    _debounceTimer?.cancel();
    final visible = _visible;
    if (!_active || visible == null || maxPreloadCount <= 0) return;
    final anchor = _backward ? visible.first : visible.last;
    final step = _backward ? -1 : 1;

    _debounceTimer = Timer(debounceDuration, () {
      if (!context.mounted) return;
      _trimPreloaded(anchor);

      for (int offset = 1; offset <= maxPreloadCount; offset++) {
        final i = anchor + step * offset;
        if (i < 0 || i >= items.length) break;
        final key = (_generation, i);
        if (!_preloaded.add(key)) continue;

        final url = urlResolver(items[i]);
        final cacheKey = cacheKeyResolver?.call(items[i]);
        final ImageProvider base = type == ReaderType.network
            ? CachedNetworkImageProvider(
                url,
                cacheManager: cacheManager,
                cacheKey: cacheKey,
              )
            : FileImage(File(url));
        // 用与显示端一致的 ResizeImage 包裹，保证预加载进入的是同一个缓存键，
        // 否则真正显示时会因 key 不同而重新解码一次，相当于白预加载。
        final ImageProvider provider = cacheWidth != null
            ? ResizeImage.resizeIfNeeded(cacheWidth, null, base)
            : base;
        precacheImage(
          provider,
          context,
          onError: (_, _) {
            // 允许再次经过该页时重试，旧章节的失败不能清掉新章节的记录。
            _preloaded.remove(key);
          },
        );
      }
    });
  }

  void _trimPreloaded(int anchor) {
    _preloaded.removeWhere((key) {
      final (gen, index) = key;
      if (gen != _generation) return true;
      return (index - anchor).abs() > keepWindow;
    });
  }

  void replaceItems(List<T> items) {
    this.items = items;
    clearPreloads();
  }

  /// 旋转屏幕或切换单双页时，按最新解码宽度重新安排可见区附近的图片。
  void invalidatePreloaded() {
    _generation++;
    _preloaded.clear();
    _schedulePreload();
  }

  /// 内存告警后等下一次可见区更新，不立即重新填充系统刚释放的缓存。
  void clearPreloads() {
    _debounceTimer?.cancel();
    _visible = null;
    _generation++;
    _preloaded.clear();
  }

  void dispose() {
    _active = false;
    clearPreloads();
  }
}
