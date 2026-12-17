import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoIcons,
        CupertinoActionSheet,
        CupertinoActionSheetAction,
        showCupertinoModalPopup;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/theme/app_theme.dart';
import 'package:cc_comic/utils/common.dart';
import 'package:cc_comic/views/comments/comment_icon.dart';
import 'package:cc_comic/views/comments/thumb_up.dart';
import 'package:cc_comic/widgets/ios/expandable_text.dart';
import 'package:cc_comic/widgets/toast.dart';
import 'package:cc_comic/widgets/ui_avatar.dart';

class CommentEntry {
  CommentEntry.fromComment(
    Comment comment, {
    this.comic,
    this.game,
    int? replyCount,
  }) : thread = comment,
       id = comment.uid,
       user = comment.user,
       text = comment.content,
       created = comment.created_at,
       pinned = comment.isTop,
       liked = comment.isLiked,
       likes = comment.likesCount,
       replies = replyCount ?? comment.totalComments ?? comment.commentsCount;

  CommentEntry.fromReply(SubComment reply)
    : thread = null,
      comic = null,
      game = null,
      id = reply.uid,
      user = reply.user,
      text = reply.content,
      created = reply.created_at,
      pinned = reply.isTop,
      liked = reply.isLiked,
      likes = reply.likesCount,
      replies = 0;

  final Comment? thread;
  final Source? comic;
  final Source? game;
  final String id;
  final Creator user;
  final String text;
  final String created;
  final bool pinned;
  final bool liked;
  final int likes;
  final int replies;
}

String commentTime(String raw) {
  final date = DateTime.tryParse(raw)?.toLocal();
  if (date == null) return raw;
  final now = DateTime.now();
  String two(int n) => n.toString().padLeft(2, '0');
  final prefix = DateUtils.isSameDay(date, now)
      ? '今天'
      : '${date.year == now.year ? "" : "${date.year}年"}${date.month}月${date.day}日';
  return '$prefix ${two(date.hour)}:${two(date.minute)}';
}

class CommentTile extends StatelessWidget {
  const CommentTile({
    super.key,
    required this.item,
    this.onThread,
    this.onReply,
    this.likeButton,
    this.original = false,
  });
  final CommentEntry item;
  final VoidCallback? onThread;
  final VoidCallback? onReply;
  final ThumbUp? likeButton;
  final bool original;

  Future<void> _menu(BuildContext context) async {
    final choice = await showCupertinoModalPopup<String>(
      context: context,
      builder: (sheet) => CupertinoActionSheet(
        title: Text(
          item.user.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (onReply != null)
            CupertinoActionSheetAction(
              onPressed: () => Navigator.pop(sheet, 'reply'),
              child: const Text('回复'),
            ),
          CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(sheet, 'copy'),
            child: const Text('复制内容'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(sheet),
          child: const Text('取消'),
        ),
      ),
    );
    if (!context.mounted) return;
    if (choice == 'reply') onReply?.call();
    if (choice == 'copy') {
      await Clipboard.setData(ClipboardData(text: item.text));
      Toast.show(message: '已复制');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final source = item.comic ?? item.game;
    final replies = item.replies;
    return Material(
      color: original ? colors.surfaceContainerLow : colors.surface,
      child: InkWell(
        onTap: onThread,
        onLongPress: () => _menu(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 16, 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                button: true,
                label: '查看${item.user.name}的资料',
                child: InkResponse(
                  onTap: () => showCreator(context, item.user),
                  child: SizedBox.square(
                    dimension: 44,
                    child: Center(
                      child: UiAvatar(
                        size: original ? 44 : 38,
                        source: item.user.avatar,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _CommentByline(item: item),
                    const SizedBox(height: 6),
                    ExpandableText(item.text, lines: original ? 6 : 5),
                    if (source != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: InkWell(
                          onTap: () {
                            if (item.comic == null) {
                              Toast.show(message: '暂不支持跳转游戏');
                            } else {
                              context.push('/details/${source.id}');
                            }
                          },
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 44),
                            child: Row(
                              children: [
                                Icon(
                                  item.comic == null
                                      ? CupertinoIcons.game_controller
                                      : CupertinoIcons.book,
                                  size: 16,
                                  color: colors.primary,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    source.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.subhead.copyWith(
                                      color: colors.primary,
                                    ),
                                  ),
                                ),
                                Icon(
                                  CupertinoIcons.chevron_right,
                                  size: 14,
                                  color: colors.primary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    if (onThread != null ||
                        likeButton != null ||
                        onReply != null)
                      Wrap(
                        spacing: 18,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (onReply != null)
                            CommentIcon(
                              onTap: onReply,
                              icon: CupertinoIcons.reply,
                              label: '回复',
                            ),
                          if (onThread != null &&
                              (replies > 0 || onReply == null))
                            CommentIcon(
                              onTap: onThread,
                              icon: CupertinoIcons.chat_bubble_2,
                              label: replies > 0 ? '$replies 条回复' : '查看回复',
                            ),
                          ?likeButton,
                        ],
                      )
                    else
                      const SizedBox(height: 14),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CommentByline extends StatelessWidget {
  const _CommentByline({required this.item});

  final CommentEntry item;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final date = Text(
      commentTime(item.created),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: AppTheme.sectionHeader.copyWith(color: colors.onSurfaceVariant),
    );
    final author = Row(
      children: [
        if (item.pinned) ...[
          Icon(CupertinoIcons.pin_fill, size: 14, color: colors.primary),
          const SizedBox(width: 2),
          Text('置顶', style: AppTheme.caption.copyWith(color: colors.primary)),
          const SizedBox(width: 6),
        ],
        Expanded(
          child: Text(
            item.user.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.rowTitle.copyWith(
              fontWeight: FontWeight.w600,
              color: colors.onSurface,
            ),
          ),
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        // Keep a readable author column in narrow side sheets and at large type.
        final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
        if (constraints.maxWidth < (item.pinned ? 300 : 250) * scale) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [author, const SizedBox(height: 2), date],
          );
        }
        return Row(
          children: [
            Expanded(child: author),
            const SizedBox(width: 8),
            Flexible(
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: date,
              ),
            ),
          ],
        );
      },
    );
  }
}
