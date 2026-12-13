import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/widgets/ios/ios_grouped_section.dart';

/// 设置页分组容器。
///
/// 对外接口保持不变（[children] + [title]），内部改为 iOS insetGrouped 样式：
/// 白底卡片 + 圆角 10 + 行间发丝线，不再使用主色染色。
class Block extends StatelessWidget {
  const Block({
    super.key,
    required this.children,
    this.title,
    this.hasLeading = true,
  });

  final List<Widget> children;
  final String? title;
  final bool hasLeading;

  @override
  Widget build(BuildContext context) {
    return IosGroupedSection(
      header: title,
      hasLeading: hasLeading,
      dividerIndent: hasLeading ? AppTheme.sectionInset + 29 + 12 : null,
      children: children,
    );
  }
}
