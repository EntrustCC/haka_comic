import 'package:cupertino_ui/cupertino_ui.dart';

/// iOS 列表行。
///
/// 44pt 触摸高度、系统色与右侧 chevron。
/// 不画自己的分隔线——分隔线由 [IosGroupedSection] 统一插入，保证缩进一致。
class IosListTile extends StatelessWidget {
  const IosListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.value,
    this.onTap,
    this.showChevron = true,
    this.destructive = false,
    this.minHeight = 44,
  });

  final String title;
  final String? subtitle;

  /// 左侧图标。
  final IconData? leading;

  /// 右侧自定义组件（优先于 [value] 与 chevron）。
  final Widget? trailing;

  /// 右侧灰字数值，如“跟随系统”、“已开启”。
  final String? value;

  final VoidCallback? onTap;

  /// 是否显示右箭头。纯展示行可关掉。
  final bool showChevron;

  /// 破坏性操作，标题显示为红色（如退出登录）。
  final bool destructive;

  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final theme = CupertinoTheme.of(context);
    final titleWidget = Text(
      title,
      style: destructive
          ? TextStyle(color: CupertinoColors.systemRed.resolveFrom(context))
          : null,
    );
    final trailingWidget =
        trailing ??
        (value == null && !showChevron
            ? null
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (value != null)
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.sizeOf(context).width * 0.36,
                      ),
                      child: Text(
                        value!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: secondary, fontSize: 16),
                      ),
                    ),
                  if (showChevron)
                    const Padding(
                      padding: EdgeInsets.only(left: 6),
                      child: CupertinoListTileChevron(),
                    ),
                ],
              ));

    // CupertinoListTile 提供系统触摸反馈和标准行高，组件 API 保持兼容。
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: CupertinoListTile(
        title: titleWidget,
        subtitle: subtitle == null ? null : Text(subtitle!),
        leading: leading == null
            ? null
            : Icon(
                leading,
                color: destructive
                    ? CupertinoColors.systemRed.resolveFrom(context)
                    : theme.primaryColor,
                size: 20,
              ),
        trailing: trailingWidget,
        onTap: onTap,
      ),
    );
  }
}
