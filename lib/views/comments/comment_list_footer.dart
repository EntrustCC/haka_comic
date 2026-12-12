import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoActivityIndicator, CupertinoIcons;
import 'package:material_ui/material_ui.dart';

class CommentListFooter extends StatelessWidget {
  const CommentListFooter({
    super.key,
    required this.loading,
    required this.failed,
    required this.empty,
    required this.more,
    required this.onLoad,
    required this.noun,
  });

  final bool loading;
  final bool failed;
  final bool empty;
  final bool more;
  final String noun;
  final VoidCallback onLoad;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CupertinoActivityIndicator()),
      );
    }
    if (failed || more) {
      return Center(
        child: TextButton(
          onPressed: onLoad,
          child: Text(failed ? '加载失败，点此重试' : '加载更多'),
        ),
      );
    }
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: empty ? 52 : 20),
      child: Column(
        children: [
          if (empty) ...[
            Icon(
              CupertinoIcons.chat_bubble_2,
              size: 38,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
          ],
          Text(
            empty ? '暂时没有$noun' : '已显示全部$noun',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}
