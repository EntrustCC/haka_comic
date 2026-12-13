import 'dart:io';

import 'package:haka_comic/database/read_record_helper.dart';
import 'package:haka_comic/views/comic_details/details_chapters_sheet.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/views/reader/widgets/reader_sheets.dart'
    show pickChapter;
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/views/comic_details/title_box.dart';
import 'package:haka_comic/views/comic_details/types.dart';

class ChaptersList extends StatefulWidget {
  const ChaptersList({
    super.key,
    required this.chapters,
    required this.startRead,
    this.readRecord,
    this.lastChapterId,
    this.lastPageNo,
    this.onRetry,
  });

  final List<Chapter> chapters;

  final ReadCallback startRead;
  final ComicReadRecord? readRecord;
  final String? lastChapterId;
  final int? lastPageNo;
  final VoidCallback? onRetry;

  @override
  State<ChaptersList> createState() => _ChaptersListState();
}

class _ChaptersListState extends State<ChaptersList> {
  void _open(Chapter chapter) {
    widget.startRead(
      chapterId: chapter.id,
      pageNo:
          chapter.id == (widget.readRecord?.chapterId ?? widget.lastChapterId)
          ? (widget.readRecord?.pageNo ?? widget.lastPageNo)
          : null,
    );
  }

  Future<void> _showAll() async {
    if (Platform.isIOS) {
      final result = await showDetailsChaptersSheet(
        context,
        chapters: widget.chapters,
        readRecord: widget.readRecord,
        latestFirst: isLatestToOldest,
        onSortChanged: (latest) {
          if (mounted) setState(() => isLatestToOldest = latest);
        },
      );
      if (mounted && result != null) _open(result);
      return;
    }
    final chapters = widget.chapters.reversed.toList();
    final result = await pickChapter(
      context,
      chapters: chapters,
      current: chapters
          .where(
            (item) =>
                item.id ==
                (widget.readRecord?.chapterId ?? widget.lastChapterId),
          )
          .firstOrNull,
      newestFirst: isLatestToOldest,
    );
    if (mounted && result != null) _open(result);
  }

  bool isLatestToOldest = true;

  List<Chapter> get sortedChapters =>
      isLatestToOldest ? widget.chapters : widget.chapters.reversed.toList();

  @override
  Widget build(BuildContext context) {
    final chapters = sortedChapters;
    final colors = Theme.of(context).colorScheme;
    return TitleBox(
      title: '目录',
      actions: [
        if (chapters.length > 1 &&
            MediaQuery.textScalerOf(context).scale(17) > 23)
          IconButton(
            tooltip: isLatestToOldest ? '切换到最早在前' : '切换到最新在前',
            onPressed: () =>
                setState(() => isLatestToOldest = !isLatestToOldest),
            icon: const Icon(CupertinoIcons.arrow_up_arrow_down, size: 20),
          )
        else if (chapters.length > 1)
          TextButton.icon(
            icon: const Icon(CupertinoIcons.arrow_up_arrow_down, size: 16),
            label: Text(isLatestToOldest ? '最新在前' : '最早在前'),
            onPressed: () =>
                setState(() => isLatestToOldest = !isLatestToOldest),
          ),
      ],
      builder: (context) {
        if (chapters.isEmpty) {
          return Center(
            child: Column(
              children: [
                const Text('暂无可读章节'),
                if (widget.onRetry != null)
                  TextButton(
                    onPressed: widget.onRetry,
                    child: const Text('重新加载目录'),
                  ),
              ],
            ),
          );
        }
        return LayoutBuilder(
          builder: (context, box) {
            final font = MediaQuery.textScalerOf(context).scale(15);
            final columns = ((box.maxWidth + 8) / (font * 7 + 32))
                .floor()
                .clamp(1, 6);
            final width = (box.maxWidth - 8 * (columns - 1)) / columns;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final chapter in chapters.take(columns * 3))
                      SizedBox(
                        width: width,
                        child: _ChapterTile(
                          chapter: chapter,
                          current:
                              chapter.id ==
                              (widget.readRecord?.chapterId ??
                                  widget.lastChapterId),
                          onTap: () => _open(chapter),
                        ),
                      ),
                  ],
                ),
                if (chapters.length > columns * 3)
                  TextButton.icon(
                    onPressed: _showAll,
                    label: Text('查看全部 ${chapters.length} 章'),
                    icon: Icon(
                      CupertinoIcons.list_bullet,
                      color: colors.primary,
                      size: 18,
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

class _ChapterTile extends StatelessWidget {
  const _ChapterTile({
    required this.chapter,
    required this.current,
    required this.onTap,
  });
  final Chapter chapter;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: current ? '上次阅读' : null,
      child: Material(
        color: current ? colors.primary.withValues(alpha: .1) : colors.surface,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                if (current) ...[
                  Icon(
                    CupertinoIcons.bookmark_fill,
                    size: 16,
                    color: colors.primary,
                  ),
                  const SizedBox(width: 4),
                ],
                Expanded(
                  child: Text(
                    chapter.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      color: current ? colors.primary : colors.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
