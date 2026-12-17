import 'package:material_ui/material_ui.dart';
import 'package:cc_comic/theme/app_theme.dart';
import 'package:cc_comic/utils/extension.dart';

/// iOS 分组列表容器（insetGrouped 风格）。
///
/// 结构：
/// ```
///   分组标题（小字、灰、左缩进 16）
///   ┌─────────────────────────┐  ← 白底、圆角 10
///   │ 行 1                     │
///   ├─────────────────────────┤  ← 发丝线，左缩进 16（避开图标）
///   │ 行 2                     │
///   └─────────────────────────┘
///   分组脚注（可选）
/// ```
///
/// 与 Material 的 `Block` 的区别：不使用任何主色染色，靠留白和白/灰对比分层。
class IosGroupedSection extends StatelessWidget {
  const IosGroupedSection({
    super.key,
    required this.children,
    this.header,
    this.headerStyle,
    this.footer,
    this.hasLeading = true,
    this.dividerIndent,
    this.cornerRadius = AppTheme.sectionRadius,
  });

  /// 分组内的行。行与行之间自动插入发丝分隔线。
  final List<Widget> children;
  final double cornerRadius;

  /// 分组标题。会以 iOS 风格显示为小号灰字。
  final String? header;
  final TextStyle? headerStyle;

  /// 分组脚注。用于补充说明。
  final String? footer;

  /// 行内是否带 leading 图标。影响分隔线的左缩进量。
  final bool hasLeading;

  /// 自定义分隔线左缩进。不传则按 [hasLeading] 推算。
  final double? dividerIndent;

  @override
  Widget build(BuildContext context) {
    final isDark = context.brightness == Brightness.dark;
    final sep = isDark ? AppTheme.darkSeparator : AppTheme.separator;
    final secondary = isDark
        ? AppTheme.darkSecondaryLabel
        : AppTheme.secondaryLabel;
    final indent = dividerIndent ?? (hasLeading ? 52 : AppTheme.sectionInset);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (header != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.sectionInset + 4,
              0,
              AppTheme.sectionInset,
              7,
            ),
            child: Semantics(
              header: true,
              child: Text(
                header!,
                style:
                    headerStyle ??
                    AppTheme.sectionHeader.copyWith(color: secondary),
              ),
            ),
          ),
        // 用 Material 而不是 Container 承载背景色：
        // 分组内可能含 Material 的 ListTile / InkWell，它们会把背景与水波纹画到
        // 最近的 Material 祖先上。若中间隔一层带背景色的 DecoratedBox，
        // Flutter 会抛 "ListTile background color or ink splashes may be invisible"。
        Material(
          color: isDark ? AppTheme.darkCardBackground : AppTheme.cardBackground,
          borderRadius: BorderRadius.circular(cornerRadius),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  Padding(
                    padding: EdgeInsets.only(left: indent),
                    child: Container(height: AppTheme.hairline, color: sep),
                  ),
                children[i],
              ],
            ],
          ),
        ),
        if (footer != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.sectionInset + 4,
              7,
              AppTheme.sectionInset,
              0,
            ),
            child: Text(
              footer!,
              style: AppTheme.sectionHeader.copyWith(color: secondary),
            ),
          ),
      ],
    );
  }
}
