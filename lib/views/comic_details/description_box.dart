import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/views/comic_details/title_box.dart';
import 'package:haka_comic/widgets/ios/expandable_text.dart';

class DescriptionBox extends StatelessWidget {
  const DescriptionBox({super.key, required this.description});

  final String? description;

  @override
  Widget build(BuildContext context) {
    final text = description?.trim() ?? '';
    return TitleBox(
      title: '简介',
      builder: (context) => text.isEmpty
          ? Text('暂无简介', style: Theme.of(context).textTheme.bodyMedium)
          : ExpandableText(text, lines: 3, selectable: true),
    );
  }
}
