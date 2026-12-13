import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart'
    show Material, MaterialType, Scaffold;

/// Cupertino 页面骨架；Material 仅承接现有消息提示，不绘制导航控件。
class IosPageScaffold extends StatelessWidget {
  const IosPageScaffold({
    super.key,
    this.title,
    required this.body,
    this.leading,
    this.trailing,
    this.onBack,
    this.backgroundColor,
    this.automaticallyImplyLeading = true,
    this.resizeToAvoidBottomInset = true,
    this.safeAreaBottom = true,
  });

  final String? title;
  final Widget body;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onBack;
  final Color? backgroundColor;
  final bool automaticallyImplyLeading;
  final bool resizeToAvoidBottomInset;
  final bool safeAreaBottom;

  @override
  Widget build(BuildContext context) {
    final background =
        backgroundColor ??
        CupertinoColors.systemGroupedBackground.resolveFrom(context);
    final canGoBack =
        automaticallyImplyLeading &&
        (onBack != null || Navigator.of(context).canPop());

    return Scaffold(
      backgroundColor: background,
      resizeToAvoidBottomInset: false,
      body: CupertinoPageScaffold(
        backgroundColor: background,
        resizeToAvoidBottomInset: resizeToAvoidBottomInset,
        navigationBar: title == null && leading == null && trailing == null
            ? null
            : CupertinoNavigationBar(
                // 原生菜单不能参与导航栏的 Hero 复制，页面仍使用 iOS 滑动转场。
                transitionBetweenRoutes: false,
                automaticBackgroundVisibility: false,
                backgroundColor: CupertinoColors.systemBackground
                    .resolveFrom(context)
                    .withValues(alpha: 0.94),
                automaticallyImplyLeading: automaticallyImplyLeading,
                previousPageTitle: '返回',
                leading:
                    leading ??
                    (canGoBack && onBack != null
                        ? SizedBox(
                            width: 88,
                            child: CupertinoNavigationBarBackButton(
                              previousPageTitle: '返回',
                              onPressed: onBack,
                            ),
                          )
                        : null),
                middle: title == null
                    ? null
                    : Text(
                        title!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                trailing: trailing,
              ),
        child: Material(
          type: MaterialType.transparency,
          child: SafeArea(bottom: safeAreaBottom, child: body),
        ),
      ),
    );
  }
}
