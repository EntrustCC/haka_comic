import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:haka_comic/theme/app_theme.dart';

class CommonPaginationFooter extends StatelessWidget {
  const CommonPaginationFooter({super.key, required this.loading});

  final bool loading;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Center(
          child: loading
              ? const CupertinoActivityIndicator(radius: 14)
              : Text(
                  '没有更多数据了',
                  style: AppTheme.caption.copyWith(
                    color: CupertinoColors.tertiaryLabel.resolveFrom(context),
                  ),
                ),
        ),
      ),
    );
  }
}
