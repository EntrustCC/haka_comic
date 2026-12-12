import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/providers/block_provider.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/extension.dart';
import 'package:haka_comic/widgets/toast.dart';
import 'package:haka_comic/widgets/ios/confirm_action.dart';
import 'package:provider/provider.dart';

class ComicTagGroup extends StatelessWidget {
  const ComicTagGroup({super.key, required this.data, required this.type});

  final Comic data;
  final String type; // '分类' or '标签'

  @override
  Widget build(BuildContext context) {
    final List<String> tags = type == '标签' ? data.tags : data.categories;
    if (tags.isEmpty) return const SizedBox.shrink();

    final paramKey = type == '标签' ? 't' : 'c';

    final colors = context.colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          type,
          style: AppTheme.subhead.copyWith(color: colors.onSurfaceVariant),
        ),
        for (final tag in tags)
          Semantics(
            button: true,
            child: Material(
              color: colors.surface,
              borderRadius: BorderRadius.circular(10),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => context.push(
                  Uri(
                    path: '/comics',
                    queryParameters: {paramKey: tag},
                  ).toString(),
                ),
                onLongPress: type == '标签'
                    ? () => _onTagLongPress(context, tag)
                    : null,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: 44,
                    minWidth: 44,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: Align(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: Text(
                        tag,
                        style: AppTheme.subhead.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _onTagLongPress(BuildContext context, String tag) async {
    final provider = context.read<BlockProvider>();
    final contains = provider.containsTag(tag);

    final action = contains ? '取消屏蔽' : '屏蔽';
    final confirmed = await confirmAction(
      context,
      title: '确定要$action「$tag」吗？',
      action: action,
    );
    if (confirmed != true || !context.mounted) return;
    contains ? provider.deleteTag(tag) : provider.insertTag(tag);
    Toast.show(message: '已$action「$tag」');
  }
}
