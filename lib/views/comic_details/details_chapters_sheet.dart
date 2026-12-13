import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:haka_comic/database/read_record_helper.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/widgets/ios/ios_glass_button.dart';
import 'package:haka_comic/widgets/ios/ios_menu_button.dart';

Future<Chapter?> showDetailsChaptersSheet(
  BuildContext context, {
  required List<Chapter> chapters,
  required ComicReadRecord? readRecord,
  required bool latestFirst,
  required ValueChanged<bool> onSortChanged,
}) => showCupertinoSheet<Chapter>(
  context: context,
  showDragHandle: true,
  hasPlatformViews: true,
  scrollableBuilder: (context, controller) => _ChaptersSheet(
    chapters: chapters,
    readRecord: readRecord,
    latestFirst: latestFirst,
    onSortChanged: onSortChanged,
    controller: controller,
  ),
);

/// 搜索、排序只改变目录视图；选章后由详情页统一进入阅读器。
class _ChaptersSheet extends StatefulWidget {
  const _ChaptersSheet({
    required this.chapters,
    required this.readRecord,
    required this.latestFirst,
    required this.onSortChanged,
    required this.controller,
  });

  final List<Chapter> chapters;
  final ComicReadRecord? readRecord;
  final bool latestFirst;
  final ValueChanged<bool> onSortChanged;
  final ScrollController controller;

  @override
  State<_ChaptersSheet> createState() => _ChaptersSheetState();
}

class _ChaptersSheetState extends State<_ChaptersSheet> {
  final _searchController = TextEditingController();
  late bool _latestFirst = widget.latestFirst;
  String _query = '';

  List<Chapter> get _visibleChapters {
    final sorted = _latestFirst ? widget.chapters : widget.chapters.reversed;
    return sorted
        .where((chapter) => chapter.title.toLowerCase().contains(_query))
        .toList();
  }

  // 统一行高参与定位计算；随 Dynamic Type 增长，章节名保留两行空间。
  double get _rowHeight => math.max(
    64.0,
    MediaQuery.textScalerOf(context).scale(17) * 1.35 * 2 + 20,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _locateCurrent(animate: false),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _locateCurrent({bool animate = true}) {
    if (!mounted || !widget.controller.hasClients) return;
    final index = _visibleChapters.indexWhere(
      (chapter) => chapter.id == widget.readRecord?.chapterId,
    );
    final offset = (math.max(0, index) * _rowHeight).clamp(
      0.0,
      widget.controller.position.maxScrollExtent,
    );
    if (animate && !MediaQuery.disableAnimationsOf(context)) {
      widget.controller.animateTo(
        offset,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    } else {
      widget.controller.jumpTo(offset);
    }
  }

  void _search(String value) {
    setState(() => _query = value.trim().toLowerCase());
    // 搜索是显式操作，仅重置抽屉内的列表，不修改详情页的滚动位置。
    if (widget.controller.hasClients) widget.controller.jumpTo(0);
  }

  void _changeSort(String id) {
    final latest = id == 'latest';
    if (latest == _latestFirst) return;
    setState(() => _latestFirst = latest);
    widget.onSortChanged(latest);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _locateCurrent(animate: false),
    );
  }

  @override
  Widget build(BuildContext context) {
    final chapters = _visibleChapters;
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground.resolveFrom(
        context,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 16, 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      '目录',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IosMenuButton(
                    tooltip: '章节排序',
                    systemImage: 'arrow.up.arrow.down',
                    icon: CupertinoIcons.arrow_up_arrow_down,
                    items: [
                      IosMenuItem(
                        id: 'latest',
                        title: '最新章节优先',
                        selected: _latestFirst,
                      ),
                      IosMenuItem(
                        id: 'oldest',
                        title: '最早章节优先',
                        selected: !_latestFirst,
                      ),
                    ],
                    onSelected: _changeSort,
                  ),
                  const SizedBox(width: 8),
                  IosGlassButton(
                    label: '关闭目录',
                    systemImage: 'xmark',
                    iconOnly: true,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: CupertinoSearchTextField(
                controller: _searchController,
                placeholder: '搜索章节名称或话数',
                onChanged: _search,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 12, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _query.isEmpty
                          ? '共 ${widget.chapters.length} 章'
                          : '找到 ${chapters.length} 章',
                      style: TextStyle(fontSize: 13, color: secondary),
                    ),
                  ),
                  if (widget.readRecord != null)
                    CupertinoButton(
                      minimumSize: const Size(44, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                        WidgetsBinding.instance.addPostFrameCallback(
                          (_) => _locateCurrent(),
                        );
                      },
                      child: const Text(
                        '定位上次阅读',
                        style: TextStyle(fontSize: 14),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: chapters.isEmpty
                  ? Center(
                      child: Text(
                        _query.isEmpty ? '暂无章节' : '没有找到相关章节',
                        style: TextStyle(color: secondary),
                      ),
                    )
                  : ListView.builder(
                      controller: widget.controller,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      itemCount: chapters.length,
                      itemExtent: _rowHeight,
                      padding: const EdgeInsets.only(bottom: 16),
                      itemBuilder: (context, index) {
                        final chapter = chapters[index];
                        final selected =
                            chapter.id == widget.readRecord?.chapterId;
                        final tint = CupertinoTheme.of(context).primaryColor;
                        return Semantics(
                          selected: selected,
                          child: CupertinoButton(
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 8,
                            ),
                            onPressed: () => Navigator.of(context).pop(chapter),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    chapter.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 17,
                                      height: 1.35,
                                      color: selected
                                          ? tint
                                          : CupertinoColors.label.resolveFrom(
                                              context,
                                            ),
                                      fontWeight: selected
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                    ),
                                  ),
                                ),
                                if (selected) ...[
                                  const SizedBox(width: 12),
                                  Icon(
                                    CupertinoIcons.bookmark_fill,
                                    size: 17,
                                    color: tint,
                                    semanticLabel:
                                        '上次读到第 ${widget.readRecord!.pageNo + 1} 页',
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
