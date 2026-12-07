import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoColors;
import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/extension.dart';

/// iOS 描边胶囊按钮。
///
/// 对应 Material 的 `ActionChip`，但去掉 Material 的填充底与 elevation：
/// iOS 的次级操作用「透明底 + 发丝描边」表达，选中时填充主色。
class IosPillButton extends StatelessWidget {
  const IosPillButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.selected = false,
    this.iconColor,
  });

  final String label;
  final Widget? icon;
  final VoidCallback? onPressed;

  /// 选中态：填充主色、文字变白。
  final bool selected;

  /// 图标单独着色（如点赞的红色爱心）。
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final isDark = context.brightness == Brightness.dark;
    final scheme = context.colorScheme;
    final disabled = onPressed == null;

    final Color bg;
    final Color fg;
    final Color border;
    if (selected) {
      bg = scheme.primary;
      fg = CupertinoColors.white;
      border = Colors.transparent;
    } else {
      bg = Colors.transparent;
      fg = disabled
          ? (isDark ? AppTheme.darkTertiaryLabel : AppTheme.tertiaryLabel)
          : (isDark ? AppTheme.darkLabel : AppTheme.label);
      border = isDark ? AppTheme.darkSeparator : AppTheme.separator;
    }

    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(99),
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 13),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: border, width: AppTheme.hairline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              IconTheme(
                data: IconThemeData(
                  size: 15,
                  color: iconColor ?? fg,
                ),
                child: icon!,
              ),
              const SizedBox(width: 5),
            ],
            Text(label, style: AppTheme.subhead.copyWith(color: fg)),
          ],
        ),
      ),
    );
  }
}
