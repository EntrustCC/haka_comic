import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/widgets/ios/ios_glass_button.dart';

/// iOS 次级操作按钮：低对比填充，选中时使用主题色。
class IosPillButton extends StatelessWidget {
  const IosPillButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.selected = false,
    this.iconColor,
    this.systemImage,
  });

  final String label;
  final Widget? icon;
  final VoidCallback? onPressed;

  /// 选中态：填充主色、文字使用主题反色。
  final bool selected;

  /// 图标单独着色（如点赞的红色爱心）。
  final Color? iconColor;
  final String? systemImage;

  @override
  Widget build(BuildContext context) {
    if (systemImage != null) {
      return IosGlassButton(
        label: label,
        systemImage: systemImage,
        selected: selected,
        prominent: selected,
        onPressed: onPressed,
      );
    }
    final theme = CupertinoTheme.of(context);
    final disabled = onPressed == null;
    final fg = selected
        ? theme.primaryColor
        : disabled
        ? CupertinoColors.tertiaryLabel.resolveFrom(context)
        : theme.primaryColor;

    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: const Size(44, 44),
      onPressed: onPressed,
      child: Container(
        constraints: const BoxConstraints(minHeight: 32),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected
              ? theme.primaryColor.withValues(alpha: 0.14)
              : CupertinoColors.secondarySystemFill.resolveFrom(context),
          borderRadius: BorderRadius.circular(AppTheme.sectionRadius),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              IconTheme(
                data: IconThemeData(size: 15, color: iconColor ?? fg),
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
