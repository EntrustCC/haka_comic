import 'package:material_ui/material_ui.dart';
import 'package:cc_comic/theme/app_theme.dart';
import 'package:cc_comic/widgets/ios/ios_grouped_section.dart';

/// 设置页分组容器。
///
/// 卡片与分组标题保留语义层级，背景不叠加玻璃或主色。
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
      cornerRadius: 20,
      headerStyle: AppTheme.title,
      hasLeading: hasLeading,
      dividerIndent: hasLeading ? AppTheme.sectionInset + 29 + 12 : null,
      children: children,
    );
  }
}
