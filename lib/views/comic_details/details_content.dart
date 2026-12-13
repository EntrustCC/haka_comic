import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:haka_comic/database/read_record_helper.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/views/comic_details/chapters_list.dart';
import 'package:haka_comic/views/comic_details/comic_actions.dart';
import 'package:haka_comic/views/comic_details/details_info.dart';
import 'package:haka_comic/views/comic_details/description_box.dart';
import 'package:haka_comic/views/comic_details/header_info.dart';
import 'package:haka_comic/views/comic_details/read_buttons.dart';
import 'package:haka_comic/views/comic_details/read_status_bar.dart';
import 'package:haka_comic/views/comic_details/recommendation.dart';
import 'package:haka_comic/views/comic_details/title_box.dart';
import 'package:haka_comic/views/comic_details/types.dart';

/// 阅读入口固定在底部；信息、目录预览和推荐共享一个滚动视图。
class DetailsContent extends StatelessWidget {
  const DetailsContent({
    super.key,
    required this.comic,
    required this.chapters,
    required this.controller,
    required this.readRecord,
    required this.onStartRead,
    required this.onShowChapters,
    required this.latestChaptersFirst,
  });

  final Comic comic;
  final List<Chapter> chapters;
  final ScrollController controller;
  final ComicReadRecord? readRecord;
  final ReadCallback onStartRead;
  final VoidCallback onShowChapters;
  final bool latestChaptersFirst;

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.paddingOf(context);
    final dockHeight =
        ComicReadButtons.heightOf(context) +
        12 +
        (insets.bottom > 12 ? insets.bottom : 12);
    final background = CupertinoColors.systemGroupedBackground.resolveFrom(
      context,
    );
    return Stack(
      children: [
        Positioned.fill(
          child: CustomScrollView(
            controller: controller,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ComicHeaderInfo(data: comic),
                      if (readRecord != null) ...[
                        const SizedBox(height: 12),
                        ReadStatusBar(
                          readRecord: readRecord,
                          onPressed: onShowChapters,
                        ),
                      ],
                      const SizedBox(height: 12),
                      ComicActionBar(comicId: comic.id, data: comic),
                      const SizedBox(height: 24),
                      DescriptionBox(description: comic.description),
                      const SizedBox(height: 20),
                      ChaptersList(
                        chapters: chapters,
                        readRecord: readRecord,
                        startRead: onStartRead,
                        onShowAll: onShowChapters,
                        latestFirst: latestChaptersFirst,
                      ),
                      const SizedBox(height: 24),
                      DetailsInfo(comic: comic),
                      const SizedBox(height: 24),
                      TitleBox(
                        title: '相关推荐',
                        builder: (context) => Recommendation(id: comic.id),
                      ),
                    ],
                  ),
                ),
              ),
              // 只增加尾部可滚动空间，悬浮操作不会遮住最后一项。
              SliverToBoxAdapter(child: SizedBox(height: dockHeight + 24)),
            ],
          ),
        ),
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: SizedBox(
              height: dockHeight + 24,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      background.withValues(alpha: 0),
                      background.withValues(alpha: 0.94),
                      background,
                    ],
                    stops: const [0, 0.65, 1],
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: ComicReadButtons(
              readRecord: readRecord,
              onStartRead: onStartRead,
              onShowChapters: onShowChapters,
              enabled: chapters.isNotEmpty,
            ),
          ),
        ),
      ],
    );
  }
}
