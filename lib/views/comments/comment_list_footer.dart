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
    this.onWrite,
  });

  final bool loading;
  final bool failed;
  final bool empty;
  final bool more;
  final String noun;
  final VoidCallback onLoad;
  final VoidCallback? onWrite;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    if (loading) {
      return Semantics(
        liveRegion: true,
        label: '正在加载$noun',
        child: const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CupertinoActivityIndicator()),
        ),
      );
    }
    if (empty && (failed || !more)) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              failed
                  ? CupertinoIcons.exclamationmark_circle
                  : CupertinoIcons.chat_bubble_2,
              size: 38,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Text(
                failed ? '$noun加载失败' : '暂时没有$noun',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            if (failed || onWrite != null)
              TextButton(
                onPressed: failed ? onLoad : onWrite,
                child: Text(failed ? '重新加载' : '写第一条$noun'),
              ),
          ],
        ),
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Text(
        '已显示全部$noun',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    );
  }
}
