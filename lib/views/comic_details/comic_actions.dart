import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/views/comic_details/action_button.dart';
import 'package:haka_comic/views/comic_details/collect_action.dart';
import 'package:haka_comic/views/comic_details/liked_action.dart';
import 'package:haka_comic/views/download/background_downloader.dart';

class ComicActionBar extends StatelessWidget {
  const ComicActionBar({
    super.key,
    required this.comicId,
    required this.data,
    required this.chapters,
    required this.onComments,
    required this.onLiked,
    required this.commentCount,
  });

  final String comicId;
  final Comic data;
  final List<Chapter> chapters;
  final VoidCallback onComments;
  final ValueChanged<bool> onLiked;
  final int commentCount;

  @override
  Widget build(BuildContext context) {
    final actions = [
      LikedAction(isLiked: data.isLiked, id: comicId, onChanged: onLiked),
      CollectAction(isFavorite: data.isFavourite, id: comicId),
      DetailAction(
        icon: const Icon(CupertinoIcons.chat_bubble_2),
        label: !data.allowComment
            ? '评论已关闭'
            : commentCount == 0
            ? '评论'
            : '评论 ${commentCount > 999 ? "999+" : commentCount}',
        hint: data.allowComment ? '查看 $commentCount 条评论' : '评论已关闭',
        onPressed: data.allowComment ? onComments : null,
      ),
      DetailAction(
        icon: const Icon(CupertinoIcons.arrow_down_circle),
        label: '下载',
        onPressed: chapters.isEmpty || !data.allowDownload
            ? null
            : () => context.push(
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
              ),
      ),
    ];
    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: LayoutBuilder(
        builder: (context, box) {
          final columns =
              box.maxWidth < MediaQuery.textScalerOf(context).scale(13) * 15
              ? 2
              : 4;
          return Wrap(
            children: [
              for (final action in actions)
                SizedBox(width: box.maxWidth / columns, child: action),
            ],
          );
        },
      ),
    );
  }
}
