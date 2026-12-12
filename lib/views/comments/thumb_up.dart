import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/views/comments/comment_icon.dart';

class ThumbUp extends StatelessWidget {
  const ThumbUp({
    super.key,
    required this.isLiked,
    required this.likesCount,
    required this.busy,
    required this.onTap,
  });

  final bool isLiked;
  final int likesCount;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CommentIcon(
      onTap: onTap,
      label: likesCount == 0 ? '赞' : '$likesCount',
      semanticsLabel: '${isLiked ? "取消点赞" : "点赞"}，$likesCount 个赞',
      loading: busy,
      selected: isLiked,
      icon: isLiked
          ? CupertinoIcons.hand_thumbsup_fill
          : CupertinoIcons.hand_thumbsup,
    );
  }
}
