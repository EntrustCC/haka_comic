import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:cc_comic/config/app_config.dart';
import 'package:flutter_context_menu/flutter_context_menu.dart';
import 'package:go_router/go_router.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/theme/app_theme.dart';
import 'package:cc_comic/utils/extension.dart';
import 'package:cc_comic/views/comics/comic_cover.dart';

/// 搜索与分类共用书架。封面保持比例，标题按系统字号单独留出两行空间。
class ComicCoverGrid extends StatelessWidget {
  const ComicCoverGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
  });

  final int? itemCount;
  final NullableIndexedWidgetBuilder itemBuilder;
  static const _coverRatio = 1 / 1.4;
  static const _lineGap = 6.0;
  static const _lines = 2;

  @override
  Widget build(BuildContext context) {
    const spacing = 12.0;
    final fontSize = MediaQuery.textScalerOf(context)
        .scale(AppTheme.subhead.fontSize!);
    final titleHeight = (fontSize * AppTheme.subhead.height!).ceil() * _lines;
    final scale = AppConf().scale;
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.crossAxisExtent;
          final target = (width > 600 ? 135 : 130) * scale;
          final columns = math.max(
            1,
            ((width + spacing) / (target + spacing)).ceil(),
          );
          // 大字号时减少列数，不缩小文字；仅依据实际可用宽度计算。
          final readable = math.max(
            1,
            ((width + spacing) / (math.max(80.0, fontSize * 4) + spacing))
                .floor(),
          );
          final count = math.min(columns, readable);
          final coverWidth = math.max(
            0.0,
            (width - spacing * (count - 1)) / count,
          );
          return SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: count,
              mainAxisSpacing: 16,
              crossAxisSpacing: spacing,
              mainAxisExtent:
                  (coverWidth / _coverRatio).ceilToDouble() +
                  _lineGap +
                  titleHeight +
                  2,
            ),
            itemCount: itemCount,
            itemBuilder: itemBuilder,
          );
        },
      ),
    );
  }
}

class SimpleListItem extends StatelessWidget {
  const SimpleListItem({
    super.key,
    required this.doc,
    this.contextMenu,
    this.onItemSelected,
    this.enableDefaultGestures = true,
    this.isSelected = false,
    this.isSelecting = false,
  });

  final ComicBase doc;
  final ContextMenu? contextMenu;
  final void Function(dynamic, ComicBase)? onItemSelected;
  final bool enableDefaultGestures;
  final bool isSelected;
  final bool isSelecting;

  @override
  Widget build(BuildContext context) {
    final item = doc;

    Widget child = _buildContent(context, item);

    if (contextMenu != null) {
      child = ContextMenuRegion(
        contextMenu: contextMenu!,
        enableDefaultGestures: enableDefaultGestures,
        onItemSelected: (value) => onItemSelected?.call(value, item),
        child: child,
      );
    }

    return child;
  }

  Widget _buildContent(BuildContext context, ComicBase item) {
    final colors = context.colorScheme;
    return Semantics(
      button: true,
      selected: isSelecting ? isSelected : null,
      child: InkWell(
        onTap: isSelecting
            ? () => onItemSelected?.call(null, item)
            : () => context.push('/details/${item.uid}'),
        borderRadius: BorderRadius.circular(AppTheme.coverRadius),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: ComicCoverGrid._coverRatio,
              child: ComicCover(
                item: item,
                isSelecting: isSelecting,
                isSelected: isSelected,
              ),
            ),
            const SizedBox(height: ComicCoverGrid._lineGap),
            Text(
              item.title,
              maxLines: ComicCoverGrid._lines,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.subhead.copyWith(
                fontWeight: FontWeight.w500,
                color: colors.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
