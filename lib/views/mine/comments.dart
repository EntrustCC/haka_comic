import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/network/http.dart';
import 'package:haka_comic/providers/user_provider.dart';
import 'package:haka_comic/views/comments/comment_list.dart';
import 'package:haka_comic/views/comments/comment_tile.dart';

class Comments extends StatelessWidget {
  const Comments({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.userSelector((p) => p.userHandler.state.data?.user);
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('我的评论')),
        body: const Center(child: Text('暂时无法获取个人资料')),
      );
    }
    return CommentList(
      key: ValueKey(user.id),
      title: '我的评论',
      noun: '评论',
      threadPath: '/personal_comments/sub_comments',
      load: (page) async {
        final data = (await fetchPersonalComments(page)).comments;
        final items = data.docs
            .map(
              (item) => CommentEntry.fromComment(
                item.toComment(user),
                comic: item.comic,
                game: item.game,
              ),
            )
            .toList();
        return (items: items, total: data.total, pages: data.pages);
      },
    );
  }
}
