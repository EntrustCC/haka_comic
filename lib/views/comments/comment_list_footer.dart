import 'package:cupertino_ui/cupertino_ui.dart';

class CommentListFooter extends StatelessWidget {
  const CommentListFooter({super.key, required this.loading});

  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: loading
            ? const CupertinoActivityIndicator(radius: 14)
            : Text(
                '没有更多数据了',
                style: TextStyle(
                  fontSize: 13,
                  color: CupertinoColors.secondaryLabel.resolveFrom(context),
                ),
              ),
      ),
    );
  }
}
