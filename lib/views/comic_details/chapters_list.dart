import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:haka_comic/database/read_record_helper.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/views/comic_details/types.dart';

/// 正文只预览阅读位置附近的章节，完整目录放进独立抽屉。
class ChaptersList extends StatelessWidget {
  const ChaptersList({
    super.key,
    required this.chapters,
    required this.startRead,
    required this.readRecord,
    required this.onShowAll,
    required this.latestFirst,
  });

  final List<Chapter> chapters;
  final ReadCallback startRead;
  final ComicReadRecord? readRecord;
  final VoidCallback onShowAll;
  final bool latestFirst;

  @override
  Widget build(BuildContext context) {
    final sorted = latestFirst ? chapters : chapters.reversed.toList();
    final currentIndex = sorted.indexWhere(
      (chapter) => chapter.id == readRecord?.chapterId,
    );
    final start = math.min(
      math.max(0, currentIndex - 1),
      math.max(0, sorted.length - 4),
    );
    final preview = sorted.skip(start).take(4).toList();
    final background = CupertinoColors.secondarySystemGroupedBackground
        .resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: const Text(
                  '目录',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            CupertinoButton(
              minimumSize: const Size(44, 44),
              padding: const EdgeInsets.only(left: 12),
              onPressed: chapters.isEmpty ? null : onShowAll,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '全部 ${chapters.length} 章',
                    style: const TextStyle(fontSize: 14),
                  ),
                  const SizedBox(width: 4),
                  const Icon(CupertinoIcons.chevron_forward, size: 13),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (preview.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Text('暂无章节', style: TextStyle(color: secondary)),
          )
        else
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: ColoredBox(
              color: background,
              child: Column(
                children: [
                  for (var index = 0; index < preview.length; index++) ...[
                    if (index > 0)
                      Padding(
                        padding: const EdgeInsets.only(left: 16),
                        child: SizedBox(
                          height: 0.5,
                          child: ColoredBox(
                            color: CupertinoColors.separator.resolveFrom(
                              context,
                            ),
                          ),
                        ),
                      ),
                    _ChapterPreviewRow(
                      chapter: preview[index],
                      readRecord: readRecord,
                      startRead: startRead,
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ChapterPreviewRow extends StatelessWidget {
  const _ChapterPreviewRow({
    required this.chapter,
    required this.readRecord,
    required this.startRead,
  });

  final Chapter chapter;
  final ComicReadRecord? readRecord;
  final ReadCallback startRead;

  @override
  Widget build(BuildContext context) {
    final current = chapter.id == readRecord?.chapterId;
    final tint = CupertinoTheme.of(context).primaryColor;
    return Semantics(
      selected: current,
      child: CupertinoButton(
        minimumSize: const Size(44, 52),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        onPressed: () => startRead(
          chapterId: chapter.id,
          pageNo: current ? readRecord!.pageNo : 0,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    chapter.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.35,
                      color: current
                          ? tint
                          : CupertinoColors.label.resolveFrom(context),
                      fontWeight: current ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                  if (current) ...[
                    const SizedBox(height: 4),
                    Text(
                      '上次读到第 ${readRecord!.pageNo + 1} 页',
                      style: TextStyle(
                        fontSize: 12,
                        color: CupertinoColors.secondaryLabel.resolveFrom(
                          context,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Icon(
              current
                  ? CupertinoIcons.bookmark_fill
                  : CupertinoIcons.chevron_forward,
              size: current ? 16 : 13,
              color: current
                  ? tint
                  : CupertinoColors.tertiaryLabel.resolveFrom(context),
            ),
          ],
        ),
      ),
    );
  }
}
