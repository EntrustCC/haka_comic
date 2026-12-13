import 'package:cupertino_ui/cupertino_ui.dart';

/// iOS 分组列表容器（insetGrouped 风格）。
///
/// 结构：
/// ```
///   分组标题（系统次要色）
///   ┌─────────────────────────┐  ← 系统分组底色、圆角 10
///   │ 行 1                     │
///   ├─────────────────────────┤  ← 发丝线，左缩进 16（避开图标）
///   │ 行 2                     │
///   └─────────────────────────┘
///   分组脚注（可选）
/// ```
///
/// 使用 CupertinoListSection 和系统色，行间距及分隔线遵循系统默认值。
class IosGroupedSection extends StatelessWidget {
  const IosGroupedSection({
    super.key,
    required this.children,
    this.header,
    this.footer,
    this.hasLeading = true,
    this.dividerIndent,
    this.cornerRadius = 10,
  });

  /// 分组内的行。行与行之间自动插入发丝分隔线。
  final List<Widget> children;

  /// 分组标题。会以 iOS 风格显示为小号灰字。
  final String? header;

  /// 分组脚注。用于补充说明。
  final String? footer;

  /// 行内是否带 leading 图标，用于设置分隔线缩进。
  final bool hasLeading;

  /// 自定义分隔线左缩进。不传则按 [hasLeading] 推算。
  final double? dividerIndent;

  final double cornerRadius;

  @override
  Widget build(BuildContext context) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final footerStyle = CupertinoTheme.of(context).textTheme.textStyle
        .merge(TextStyle(fontSize: 13, color: secondary));

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (header != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 16, 7),
            child: Text(header!, style: footerStyle),
          ),
        CupertinoListSection.insetGrouped(
          margin: EdgeInsets.zero,
          hasLeading: hasLeading,
          additionalDividerMargin: dividerIndent == null
              ? null
              : (dividerIndent! - 14).clamp(0, double.infinity),
          decoration: BoxDecoration(
            color: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(
              context,
            ),
            borderRadius: BorderRadius.circular(cornerRadius),
          ),
          children: children,
        ),
        if (footer != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 7, 16, 0),
            child: Text(footer!, style: footerStyle),
          ),
      ],
    );
  }
}
