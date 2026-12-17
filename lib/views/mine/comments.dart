import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:cc_comic/network/http.dart';
import 'package:cc_comic/providers/user_provider.dart';
import 'package:cc_comic/views/comments/comment_list.dart';
import 'package:cc_comic/views/comments/comment_tile.dart';
import 'package:cc_comic/widgets/ios/ios_grouped_section.dart';
import 'package:cc_comic/widgets/ios/ios_list_tile.dart';
import 'package:cc_comic/widgets/ios/ios_page_scaffold.dart';

class Comments extends StatelessWidget {
  const Comments({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.userSelector((p) => p.userHandler.state.data?.user);
    if (user == null) {
      return IosPageScaffold(
        title: '我的评论',
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: const SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: IosGroupedSection(
                cornerRadius: 20,
                children: [
                  IosListTile(
                    leading: CupertinoIcons.person_crop_circle,
                    title: '暂时无法获取个人资料',
                    subtitle: '个人资料加载后可查看你发表的评论。',
                    showChevron: false,
                  ),
                ],
              ),
            ),
          ),
        ),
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
