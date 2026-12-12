import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/views/comments/comment_list.dart';
import 'package:haka_comic/views/comments/comment_tile.dart';
import 'package:haka_comic/widgets/ui_avatar.dart';

class CommentPreview extends StatelessWidget {
  const CommentPreview({
    super.key,
    required this.count,
    required this.preview,
    required this.onOpen,
    required this.onWrite,
    required this.onThread,
  });

  final int count;
  final CommentBatch? preview;
  final VoidCallback onOpen;
  final VoidCallback onWrite;
  final ValueChanged<CommentEntry> onThread;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final items = preview?.items.take(2) ?? const <CommentEntry>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: onOpen,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      '评论 · $count',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.title,
                    ),
                  ),
                ),
                Text(
                  '查看全部',
                  style: AppTheme.subhead.copyWith(color: colors.primary),
                ),
                const SizedBox(width: 4),
                Icon(
                  CupertinoIcons.chevron_right,
                  size: 15,
                  color: colors.primary,
                ),
              ],
            ),
          ),
        ),
        Material(
          color: colors.surface,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final item in items) ...[
                InkWell(
                  onTap: () => onThread(item),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        UiAvatar(size: 32, source: item.user.avatar),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  if (item.pinned) ...[
                                    Icon(
                                      CupertinoIcons.pin_fill,
                                      size: 14,
                                      color: colors.primary,
                                    ),
                                    const SizedBox(width: 4),
                                  ],
                                  Expanded(
                                    child: Text(
                                      item.user.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTheme.subhead.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                  if (item.replies > 0)
                                    Text(
                                      '${item.replies} 条回复',
                                      style: AppTheme.caption.copyWith(
                                        color: colors.primary,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              Text(
                                item.text,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.rowTitle,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Divider(
                  height: AppTheme.hairline,
                  indent: 56,
                  color: colors.outlineVariant,
                ),
              ],
              InkWell(
                onTap: onWrite,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 16,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        CupertinoIcons.pencil,
                        size: 20,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          count == 0 ? '写下第一条评论' : '写评论…',
                          style: AppTheme.rowTitle.copyWith(
                            color: colors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
