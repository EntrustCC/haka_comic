import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/database/read_record_helper.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/utils/ui.dart';
import 'package:haka_comic/views/comic_details/collect_action.dart';
import 'package:haka_comic/views/comic_details/liked_action.dart';
import 'package:haka_comic/views/comic_details/types.dart';
import 'package:haka_comic/views/download/background_downloader.dart';
import 'package:haka_comic/widgets/ios/ios_pill_button.dart';

class ComicActionBar extends StatelessWidget {
  const ComicActionBar({
    super.key,
    required this.comicId,
    required this.data,
    required this.readRecord,
    required this.onStartRead,
    required this.chapters,
  });

  final String comicId;
  final Comic data;
  final ComicReadRecord? readRecord;
  final ReadCallback onStartRead;
  final List<Chapter> chapters;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (UiMode.notM1(context))
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              IosPillButton(
                icon: const Icon(CupertinoIcons.book),
                label: '从头开始',
                onPressed: () => onStartRead(),
              ),
              if (readRecord != null)
                IosPillButton(
                  icon: const Icon(CupertinoIcons.bookmark),
                  label: '继续阅读',
                  onPressed: () => onStartRead(
                    chapterId: readRecord!.chapterId,
                    pageNo: readRecord!.pageNo,
                  ),
                ),
            ],
          ),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            LikedAction(isLiked: data.isLiked, id: comicId),
            CollectAction(isFavorite: data.isFavourite, id: comicId),
            IosPillButton(
              icon: const Icon(CupertinoIcons.chat_bubble),
              label: '${data.commentsCount}',
              onPressed: data.allowComment
                  ? () {
                      context.push('/comments/$comicId');
                    }
                  : null,
            ),
            IosPillButton(
              icon: const Icon(CupertinoIcons.arrow_down_circle),
              label: '下载',
              onPressed: () {
                context.push(
                  '/downloader',
                  extra: {
                    'chapters': chapters,
                    'downloadComic': DownloadComic(
                      id: comicId,
                      title: data.title,
                      cover: data.thumb.url,
                      image: data.thumb,
                    ),
                  },
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}
