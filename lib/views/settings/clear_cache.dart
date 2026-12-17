import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:cc_comic/widgets/ios/confirm_action.dart';
import 'package:cc_comic/utils/comic_exporter.dart';
import 'package:cc_comic/views/settings/widgets/menu_list_tile.dart';
import 'package:cc_comic/widgets/retry_for_image.dart';
import 'package:cc_comic/widgets/toast.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

const _cachedNetworkImageCeCacheFolderName = 'cached_network_image_ce';
const _cachedNetworkImageCeHiveName = 'hive';

class ClearCache extends StatefulWidget {
  const ClearCache({super.key, this.rowBuilder});

  final Widget Function(BuildContext, String, VoidCallback?)? rowBuilder;

  @override
  State<ClearCache> createState() => _ClearCacheState();
}

class _ClearCacheState extends State<ClearCache> {
  int? _cacheSize;
  int _sizeRequest = 0;
  bool _isClearing = false;
  bool _isCalculating = false;

  // 获取缓存目录
  Future<List<String>> _getCacheDirs() async {
    final tempDir = await getTemporaryDirectory();
    final cachedNetworkImageCeCachePath = p.join(
      tempDir.path,
      _cachedNetworkImageCeCacheFolderName,
    );
    final cacheDir = await getApplicationCacheDirectory();
    final exportTemp = p.join(cacheDir.path, exportFileTempDir);
    return [cachedNetworkImageCeCachePath, exportTemp];
  }

  // 计算缓存大小
  static int _calculateCacheSizeIsolate(List<String> dirPaths) {
    int totalSize = 0;
    for (var dirPath in dirPaths) {
      final dir = Directory(dirPath);
      if (dir.existsSync()) {
        final files = dir.listSync(recursive: true);
        for (var file in files) {
          if (file.path.contains(_cachedNetworkImageCeHiveName)) {
            // 跳过 Hive 数据库目录，不计算其大小
            continue;
          }
          if (file is File) {
            totalSize += file.lengthSync();
          }
        }
      }
    }
    return totalSize;
  }

  static Future<void> _clearCache(List<String> dirPaths) async {
    cacheManager.emptyCache(); // 清空 cached_network_image_ce 的缓存
    for (var dirPath in dirPaths) {
      final cacheDir = Directory(dirPath);
      if (cacheDir.existsSync()) {
        cacheDir.listSync().forEach((item) {
          if (item is File) {
            item.deleteSync();
          } else if (item is Directory) {
            if (p.basename(item.path) == _cachedNetworkImageCeHiveName) {
              // 跳过 Hive 数据库目录，不删除
              return;
            }
            item.deleteSync(recursive: true);
          }
        });
      }
    }
  }

  // 格式化文件大小
  String formatSize(int bytes) {
    if (bytes <= 0) return "0 B";
    const suffixes = ["B", "KB", "MB", "GB", "TB"];
    int i = (log(bytes) / log(1024)).floor();
    return '${(bytes / pow(1024, i)).toStringAsFixed(2)} ${suffixes[i]}';
  }

  // 清理缓存
  Future<void> _handleClearCache() async {
    ++_sizeRequest;
    setState(() {
      _isClearing = true;
      _isCalculating = false;
    });
    try {
      final paths = await _getCacheDirs();
      await compute(_clearCache, paths);
      if (!mounted) return;
      await _loadCacheSize();
      if (mounted) Toast.show(message: '缓存已清理');
    } catch (e) {
      if (mounted) Toast.show(message: '清理缓存失败');
    } finally {
      if (mounted) setState(() => _isClearing = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _loadCacheSize();
  }

  Future<void> _loadCacheSize() async {
    final request = ++_sizeRequest;
    setState(() => _isCalculating = true);
    int? size;
    try {
      final paths = await _getCacheDirs();
      size = await compute(_calculateCacheSizeIsolate, paths);
    } catch (_) {
      // A temporary file can disappear while the directory is being counted.
    }
    if (!mounted || request != _sizeRequest) return;
    setState(() {
      _cacheSize = size;
      _isCalculating = false;
    });
  }

  Future<void> _confirm() async {
    final confirmed = await confirmAction(
      context,
      title: '清理图片和临时文件缓存？',
      action: '清理缓存',
    );
    if (mounted && confirmed == true && !_isClearing) await _handleClearCache();
  }

  @override
  Widget build(BuildContext context) {
    final value = _isClearing
        ? '清理中…'
        : _isCalculating
        ? '计算中…'
        : _cacheSize == null
        ? '大小未知'
        : formatSize(_cacheSize!);
    final onTap = _isClearing ? null : _confirm;
    return widget.rowBuilder?.call(context, value, onTap) ??
        MenuListTile.withAction(
          icon: CupertinoIcons.trash,
          title: '清理缓存',
          value: value,
          onTap: onTap,
        );
  }
}
