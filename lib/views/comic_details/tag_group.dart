import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/providers/block_provider.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/extension.dart';
import 'package:haka_comic/widgets/toast.dart';
import 'package:provider/provider.dart';

class ComicTagGroup extends StatelessWidget {
  const ComicTagGroup({
    super.key,
    required this.data,
    required this.type,
  });

  final Comic data;
  final String type; // '分类' or '标签'

  @override
  Widget build(BuildContext context) {
    final List<String> tags =
        type == '标签' ? data.tags : data.categories;
    if (tags.isEmpty) return const SizedBox.shrink();

    final paramKey = type == '标签' ? 't' : 'c';

    final isDark = Theme.brightnessOf(context) == Brightness.dark;
    final fill = isDark ? AppTheme.darkFill : AppTheme.fill;
    final labelColor = isDark ? AppTheme.darkLabel : AppTheme.label;
    final radius = BorderRadius.circular(6);

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        // 前缀用主色描边，是整组里唯一带颜色的元素，
        // 一眼能区分"这是分类/标签"，又不会整片染色。
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: context.colorScheme.primary.withValues(alpha: 0.4),
              width: AppTheme.hairline,
            ),
          ),
          child: Text(
            type,
            style: AppTheme.caption.copyWith(
              color: context.colorScheme.primary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        ...tags.map(
          (e) => GestureDetector(
            onTap: () => context.push('/comics?$paramKey=$e'),
            onLongPress: type == '标签'
                ? () => _onTagLongPress(context, e)
                : null,
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                borderRadius: radius,
                color: fill,
              ),
              child: Text(
                e,
                style: AppTheme.caption.copyWith(color: labelColor),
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

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(contains ? '取消屏蔽' : '屏蔽'),
          content: Text(contains ? '确定要取消对「$tag」的屏蔽吗？' : '确定要屏蔽「$tag」吗？'),
          actions: [
            TextButton(
              onPressed: () => context.pop(),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () {
                context.pop();
                contains ? provider.deleteTag(tag) : provider.insertTag(tag);
                Toast.show(message: contains ? '已取消屏蔽「$tag」' : '已屏蔽「$tag」');
              },
              child: const Text('确定'),
            ),
          ],
        );
      },
    );
  }
}
