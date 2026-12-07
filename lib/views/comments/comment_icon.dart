import 'package:cupertino_ui/cupertino_ui.dart';

class CommentIcon extends StatelessWidget {
  const CommentIcon({
    super.key,
    this.onTap,
    this.loading = false,
    required this.icon,
    required this.count,
    this.semanticLabel = '评论',
  });

  final VoidCallback? onTap;

  final bool loading;

  final Icon icon;

  final int count;

  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: semanticLabel,
      value: '$count',
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: const Size(44, 44),
        onPressed: onTap,
        child: SizedBox(
          width: 44,
          child: Row(
            spacing: 5,
            mainAxisSize: .min,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              loading
                  ? CupertinoActivityIndicator(
                      radius: 6,
                      color: CupertinoColors.secondaryLabel.resolveFrom(
                        context,
                      ),
                    )
                  : IconTheme.merge(
                      data: IconThemeData(
                        size: 16,
                        color: CupertinoColors.secondaryLabel.resolveFrom(
                          context,
                        ),
                      ),
                      child: icon,
                    ),
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 13,
                  color: CupertinoColors.secondaryLabel.resolveFrom(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
