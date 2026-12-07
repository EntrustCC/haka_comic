import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:haka_comic/views/reader/providers/reader_provider.dart';
import 'package:haka_comic/widgets/ios/ios_page_scaffold.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

/// 目录以系统样式的 sheet 展示，继续使用虚拟列表定位当前章节。
class ReaderChaptersSheet extends StatelessWidget {
  const ReaderChaptersSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final chapters = context.selector((p) => p.chapters);
    final current = context.selector((p) => p.chapterIndex);
    return IosPageScaffold(
      title: '目录',
      automaticallyImplyLeading: false,
      trailing: CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('完成'),
      ),
      body: chapters.isEmpty
          ? const Center(child: Text('暂无章节'))
          : ScrollablePositionedList.builder(
              initialScrollIndex: current.clamp(0, chapters.length - 1),
              itemCount: chapters.length,
              padding: const EdgeInsets.symmetric(vertical: 12),
              itemBuilder: (context, index) {
                final chapter = chapters[index];
                return DecoratedBox(
                  decoration: BoxDecoration(
                    color: CupertinoColors.secondarySystemGroupedBackground
                        .resolveFrom(context),
                    border: Border(
                      bottom: BorderSide(
                        width: 0.5,
                        color: CupertinoColors.separator.resolveFrom(context),
                      ),
                    ),
                  ),
                  child: CupertinoListTile(
                    title: Text(
                      chapter.title,
                      maxLines: 2,
                      style: TextStyle(
                        color: current == index
                            ? CupertinoTheme.of(context).primaryColor
                            : CupertinoColors.label.resolveFrom(context),
                      ),
                    ),
                    trailing: current == index
                        ? const Icon(CupertinoIcons.check_mark, size: 18)
                        : null,
                    onTap: current == index
                        ? null
                        : () {
                            final reader = context.reader;
                            Navigator.of(context).pop();
                            reader.go(chapter);
                          },
                  ),
                );
              },
            ),
    );
  }
}
