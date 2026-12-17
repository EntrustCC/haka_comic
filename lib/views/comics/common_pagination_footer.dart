import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:cc_comic/theme/app_theme.dart';

class CommonPaginationFooter extends StatelessWidget {
  const CommonPaginationFooter({
    super.key,
    required this.loading,
    this.onLoadMore,
    this.onRetry,
    this.showEnd = false,
  });

  final bool loading;
  final VoidCallback? onLoadMore;
  final VoidCallback? onRetry;
  final bool showEnd;

  @override
  Widget build(BuildContext context) {
    final action = onRetry ?? onLoadMore;
    return SliverToBoxAdapter(
      child: loading || action != null || showEnd
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: loading
                    ? Semantics(
                        liveRegion: true,
                        label: '正在加载漫画',
                        child: const CupertinoActivityIndicator(radius: 12),
                      )
                    : action != null
                    ? CupertinoButton(
                        onPressed: action,
                        child: Text(onRetry != null ? '加载失败，点按重试' : '加载更多'),
                      )
                    : Text(
                        '没有更多数据了',
                        style: AppTheme.caption.copyWith(
                          color: CupertinoColors.secondaryLabel.resolveFrom(
                            context,
                          ),
                        ),
                      ),
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}
