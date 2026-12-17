import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/views/comic_details/action_button.dart';
import 'package:cc_comic/views/comic_details/collect_action.dart';
import 'package:cc_comic/views/comic_details/liked_action.dart';
import 'package:cc_comic/views/download/background_downloader.dart';
import 'package:cc_comic/widgets/ios/ios_menu_button.dart';

/// iOS 直接显示锚定在按钮上的 UIMenu，不在原生视图上叠加模糊弹层。
class ComicMoreMenu extends StatelessWidget {
  const ComicMoreMenu({
    super.key,
    required this.onCopyTitle,
    required this.onChooseFolder,
    this.onRestart,
  });

  final VoidCallback onCopyTitle;
  final VoidCallback onChooseFolder;
  final VoidCallback? onRestart;

  @override
  Widget build(BuildContext context) {
    return IosMenuButton(
      tooltip: '更多操作',
      items: [
        const IosMenuItem(id: 'copy', title: '复制标题', systemImage: 'doc.on.doc'),
        const IosMenuItem(
          id: 'folder',
          title: '放入收藏夹',
          systemImage: 'folder.badge.plus',
        ),
        if (onRestart != null)
          const IosMenuItem(
            id: 'restart',
            title: '从头开始',
            systemImage: 'backward.end',
          ),
      ],
      onSelected: (id) {
        switch (id) {
          case 'copy':
            onCopyTitle();
          case 'folder':
            onChooseFolder();
          case 'restart':
            onRestart?.call();
        }
      },
    );
  }
}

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
      borderRadius: BorderRadius.circular(20),
      child: LayoutBuilder(
        builder: (context, box) {
          final columns =
              box.maxWidth < MediaQuery.textScalerOf(context).scale(13) * 18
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
