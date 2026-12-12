import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/extension.dart';

/// iOS 列表行。
///
/// 对齐 [AppTheme.rowHeight] 的 44pt 行高，右侧 chevron 是 iOS 的标志性元素。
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
    this.isChoice = false,
    this.destructive = false,
    this.minHeight = AppTheme.rowHeight,
  });

  final String title;
  final String? subtitle;

  /// 左侧图标。会自动套上 iOS 风格的圆角方块底。
  final IconData? leading;

  /// 右侧自定义组件（优先于 [value] 与 chevron）。
  final Widget? trailing;

  /// 右侧灰字数值，如"System"、"已开启"。
  final String? value;

  final VoidCallback? onTap;

  /// 是否显示右箭头。纯展示行可关掉。
  final bool showChevron;
  final bool isChoice;

  /// 破坏性操作，标题显示为红色（如退出登录）。
  final bool destructive;

  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final isDark = context.brightness == Brightness.dark;
    final labelColor = destructive
        ? context.colorScheme.error
        : (isDark ? AppTheme.darkLabel : AppTheme.label);
    final secondary = isDark
        ? AppTheme.darkSecondaryLabel
        : AppTheme.secondaryLabel;
    final tertiary = isDark
        ? AppTheme.darkTertiaryLabel
        : AppTheme.tertiaryLabel;

    final stacked =
        value != null &&
        trailing == null &&
        (MediaQuery.textScalerOf(context).scale(16) > 20 ||
            MediaQuery.sizeOf(context).width < 360);
    return Semantics(
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.sectionInset,
              vertical: 8,
            ),
            child: Row(
              children: [
                if (leading != null) ...[
                  Container(
                    width: 29,
                    height: 29,
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF2C2C2E)
                          : const Color(0xFFF2F2F7),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Icon(
                      leading,
                      size: 17,
                      color: destructive
                          ? context.colorScheme.error
                          : context.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title,
                        style: AppTheme.rowTitle.copyWith(color: labelColor),
                      ),
                      if (stacked)
                        Text(
                          value!,
                          style: AppTheme.subhead.copyWith(color: secondary),
                        ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: AppTheme.sectionHeader.copyWith(
                            color: secondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null)
                  trailing!
                else ...[
                  if (value != null && !stacked)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width * 0.36,
                        ),
                        child: Text(
                          value!,
                          textAlign: TextAlign.right,
                          style: AppTheme.rowTitle.copyWith(color: secondary),
                        ),
                      ),
                    ),
                  if (showChevron)
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Icon(
                        isChoice
                            ? CupertinoIcons.chevron_up_chevron_down
                            : CupertinoIcons.chevron_right,
                        size: 15,
                        color: isChoice ? secondary : tertiary,
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
