import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/utils/common.dart';
import 'package:haka_comic/views/comic_details/collect_action.dart';
import 'package:haka_comic/views/comic_details/liked_action.dart';

/// 收藏保持直接入口，社交操作降低视觉权重；下载收进页面的更多菜单。
class ComicActionBar extends StatelessWidget {
  const ComicActionBar({super.key, required this.comicId, required this.data});

  final String comicId;
  final Comic data;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 12,
    runSpacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      CollectAction(isFavorite: data.isFavourite, id: comicId),
      LikedAction(isLiked: data.isLiked, id: comicId),
      CupertinoButton(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        minimumSize: const Size(44, 44),
        onPressed: data.allowComment
            ? () => context.push('/comments/$comicId')
            : null,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(CupertinoIcons.chat_bubble, size: 18),
            const SizedBox(width: 6),
            Text(
              '${formatNumber(data.commentsCount)} 条评论',
              style: const TextStyle(fontSize: 14),
            ),
          ],
        ),
      ),
    ],
  );
}
