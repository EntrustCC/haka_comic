import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:haka_comic/theme/app_theme.dart';

/// 登录相关页面的主操作按钮。加载时接收触控以阻止重复提交。
class LoginRouteButton extends StatelessWidget {
  const LoginRouteButton({
    super.key,
    required this.label,
    required this.loading,
    this.onPressed,
  });

  final String label;
  final bool loading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton.filled(
      minimumSize: const Size.fromHeight(44),
      borderRadius: BorderRadius.circular(AppTheme.sectionRadius),
      onPressed: loading ? () {} : onPressed,
      child: loading
          ? const CupertinoActivityIndicator(color: CupertinoColors.white)
          : Text(
              label,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
    );
  }
}
