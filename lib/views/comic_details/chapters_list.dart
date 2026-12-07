import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/views/comic_details/title_box.dart';
import 'package:haka_comic/views/comic_details/types.dart';

class ChaptersList extends StatefulWidget {
  const ChaptersList({
    super.key,
    required this.chapters,
    required this.startRead,
  });

  final List<Chapter> chapters;

  final ReadCallback startRead;

  @override
  State<ChaptersList> createState() => _ChaptersListState();
}

class _ChaptersListState extends State<ChaptersList> {
  static const _initialCount = 40;

  bool expand = false;
  bool isLatestToOldest = true;

  List<Chapter> get sortedChapters =>
      isLatestToOldest ? widget.chapters : widget.chapters.reversed.toList();

  @override
  Widget build(BuildContext context) {
    return TitleBox(
      title: '目录',
      actions: [
        CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () {
            setState(() {
              isLatestToOldest = !isLatestToOldest;
            });
          },
          child: Icon(
            isLatestToOldest
                ? CupertinoIcons.arrow_down_to_line
                : CupertinoIcons.arrow_up_to_line,
            size: 20,
            color: CupertinoColors.label.resolveFrom(context),
            semanticLabel: isLatestToOldest ? '最新章节优先' : '最早章节优先',
          ),
        ),
      ],
      builder: (context) {
        if (widget.chapters.isEmpty) {
          return SizedBox(
            height: 88,
            child: Center(
              child: Text(
                '暂无章节',
                style: AppTheme.subhead.copyWith(
                  color: CupertinoColors.secondaryLabel.resolveFrom(context),
                ),
              ),
            ),
          );
        }

        return _buildChapterList();
      },
    );
  }

  Widget _buildChapterList() {
    final chapters = expand
        ? sortedChapters
        : sortedChapters.take(_initialCount).toList();

    return CustomScrollView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      slivers: [
        SliverList.separated(
          itemCount: chapters.length,
          itemBuilder: (context, index) => _ChapterRow(
            chapter: chapters[index],
            onTap: () => widget.startRead(chapterId: chapters[index].id),
          ),
          separatorBuilder: (context, index) => Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Container(
              height: AppTheme.hairline,
              color: CupertinoColors.separator.resolveFrom(context),
            ),
          ),
        ),
        if (widget.chapters.length > _initialCount)
          SliverToBoxAdapter(
            child: CupertinoButton(
              minimumSize: const Size(44, 44),
              onPressed: () => setState(() => expand = !expand),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 4,
                children: [
                  Text(expand ? '收起' : '显示全部 ${widget.chapters.length} 章'),
                  Icon(
                    expand
                        ? CupertinoIcons.chevron_up
                        : CupertinoIcons.chevron_down,
                    size: 15,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ChapterRow extends StatelessWidget {
  const _ChapterRow({required this.chapter, required this.onTap});

  final Chapter chapter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  chapter.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body,
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                CupertinoIcons.chevron_right,
                size: 16,
                color: CupertinoColors.tertiaryLabel.resolveFrom(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
