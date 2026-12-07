import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/utils/common.dart';
import 'package:haka_comic/views/comments/comment_icon.dart';
import 'package:haka_comic/views/comments/comment_list_footer.dart';
import 'package:haka_comic/views/comments/thumb_up.dart';
import 'package:haka_comic/widgets/ui_avatar.dart';

class SourceItem {
  final String createdAt;

  final String content;

  final Creator user;

  final String id;

  final bool isLiked;

  final int likesCount;

  final int commentsCount;

  const SourceItem({
    required this.createdAt,
    required this.content,
    required this.user,
    required this.id,
    required this.isLiked,
    required this.likesCount,
    required this.commentsCount,
  });
}

const kBottomBoxHeight = 44.0;

class CommentList extends StatelessWidget {
  const CommentList({
    super.key,
    this.topBuilder,
    required this.scrollController,
    required this.data,
    required this.loading,
    this.onCommentIconTap,
    this.onBottomBoxTap,
  });

  final WidgetBuilder? topBuilder;

  final ScrollController scrollController;

  final List<SourceItem> data;

  final bool loading;

  final void Function(int)? onCommentIconTap;

  final VoidCallback? onBottomBoxTap;

  @override
  Widget build(BuildContext context) {
    final background = CupertinoColors.secondarySystemGroupedBackground
        .resolveFrom(context);
    final separator = CupertinoColors.separator.resolveFrom(context);
    final hairline = 1 / MediaQuery.devicePixelRatioOf(context);
    return Column(
      children: [
        if (topBuilder != null) topBuilder!(context),
        Expanded(
          child: ListView.separated(
            padding: EdgeInsets.zero,
            controller: scrollController,
            // 每条评论共用一条发丝线，避免卡片头、正文、操作被拆成多段。
            separatorBuilder: (context, index) => index >= data.length - 1
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(left: 68, right: 16),
                    child: Divider(
                      height: hairline,
                      thickness: hairline,
                      color: separator,
                    ),
                  ),
            itemBuilder: (context, index) {
              if (index >= data.length) {
                return CommentListFooter(loading: loading);
              }

              final item = data[index];
              final time = getFormattedTime(item.createdAt);

              return ColoredBox(
                color: background,
                child: _CommentRow(
                  item: item,
                  time: time,
                  onReply: onCommentIconTap == null
                      ? null
                      : () => onCommentIconTap!(index),
                ),
              );
            },
            itemCount: data.length + 1,
          ),
        ),
        if (onBottomBoxTap != null)
          Container(
            padding: const .symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: separator, width: hairline),
              ),
              color: CupertinoColors.secondarySystemGroupedBackground
                  .resolveFrom(context),
            ),
            child: GestureDetector(
              onTap: onBottomBoxTap,
              behavior: HitTestBehavior.opaque,
              child: Container(
                height: kBottomBoxHeight,
                padding: const .symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  borderRadius: .circular(99),
                  color: CupertinoColors.tertiarySystemFill.resolveFrom(
                    context,
                  ),
                ),
                child: Row(
                  children: [
                    Text(
                      '评论',
                      style: TextStyle(
                        fontSize: 16,
                        color: CupertinoColors.placeholderText.resolveFrom(
                          context,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      CupertinoIcons.paperplane,
                      size: 18,
                      color: CupertinoColors.secondaryLabel.resolveFrom(
                        context,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _CommentRow extends StatelessWidget {
  const _CommentRow({
    required this.item,
    required this.time,
    required this.onReply,
  });

  final SourceItem item;
  final String time;
  final VoidCallback? onReply;

  @override
  Widget build(BuildContext context) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            button: true,
            label: '查看 ${item.user.name} 的资料',
            child: GestureDetector(
              onTap: () => showCreator(context, item.user),
              child: UiAvatar(source: item.user.avatar, size: 38),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.user.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      time,
                      style: TextStyle(fontSize: 12, color: secondary),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  item.content,
                  style: const TextStyle(fontSize: 16, height: 1.4),
                ),
                const SizedBox(height: 2),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ThumbUp(
                      isLiked: item.isLiked,
                      likesCount: item.likesCount,
                      id: item.id,
                    ),
                    if (onReply != null)
                      CommentIcon(
                        onTap: onReply,
                        icon: const Icon(CupertinoIcons.reply, size: 16),
                        count: item.commentsCount,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CommentErrorState extends StatelessWidget {
  const CommentErrorState({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
            ),
            const SizedBox(height: 8),
            CupertinoButton(onPressed: onRetry, child: const Text('重新加载')),
          ],
        ),
      ),
    );
  }
}
