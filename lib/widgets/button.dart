import 'package:cupertino_ui/cupertino_ui.dart';

enum ButtonType { filled, text }

/// 保留业务按钮接口，统一使用 Cupertino 的点击反馈和 loading 状态。
class Button extends StatelessWidget {
  const Button({
    super.key,
    required this.type,
    required this.child,
    this.onPressed,
    this.isLoading = false,
  });
  const Button.filled({
    super.key,
    required this.child,
    this.onPressed,
    this.isLoading = false,
  }) : type = ButtonType.filled;
  const Button.text({
    super.key,
    required this.child,
    this.onPressed,
    this.isLoading = false,
  }) : type = ButtonType.text;

  final ButtonType type;
  final Widget child;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final filled = type == ButtonType.filled;
    final content = isLoading
        ? CupertinoActivityIndicator(
            radius: filled ? 10 : 8,
            color: filled ? CupertinoColors.white : null,
          )
        : child;
    if (filled) {
      return CupertinoButton.filled(
        onPressed: isLoading ? null : onPressed,
        disabledColor: isLoading
            ? CupertinoTheme.of(context).primaryColor
            : CupertinoColors.tertiarySystemFill,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        borderRadius: BorderRadius.circular(12),
        child: content,
      );
    }
    return CupertinoButton(
      onPressed: isLoading ? null : onPressed,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: content,
    );
  }
}
