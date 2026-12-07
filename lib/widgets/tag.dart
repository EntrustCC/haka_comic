import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/extension.dart';

enum TagSize { small, medium, large }

/// iOS 风格标签胶囊。
///
/// 默认是中性填充（`systemFill`），而不是 Material 的染色胶囊——
/// iOS 上标签属于"信息"而非"可交互控件"，不该抢主色的注意力。
class Tag extends StatelessWidget {
  const Tag({
    super.key,
    required this.tag,
    this.size = TagSize.small,
    this.color,
    this.onPressed,
  });

  final String tag;
  final TagSize size;
  final Color? color;
  final Function()? onPressed;

  @override
  Widget build(BuildContext context) {
    final isDark = context.brightness == Brightness.dark;

    final textStyle = switch (size) {
      TagSize.small => AppTheme.caption,
      TagSize.medium => AppTheme.subhead,
      TagSize.large => AppTheme.body,
    };

    final padding = switch (size) {
      TagSize.small => const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      TagSize.medium => const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      TagSize.large => const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    };

    final radius = BorderRadius.circular(99);

    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: radius,
        color: color ?? (isDark ? AppTheme.darkFill : AppTheme.fill),
      ),
      child: Text(
        tag,
        style: textStyle.copyWith(
          color: isDark ? AppTheme.darkLabel : AppTheme.label,
        ),
      ),
    );

    if (onPressed == null) return content;

    return GestureDetector(
      onTap: onPressed,
      behavior: HitTestBehavior.opaque,
      child: content,
    );
  }
}
