import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart' show SelectionArea;
import 'package:haka_comic/views/comic_details/title_box.dart';

class DescriptionBox extends StatefulWidget {
  const DescriptionBox({super.key, required this.description});

  final String? description;

  @override
  State<DescriptionBox> createState() => _DescriptionBoxState();
}

class _DescriptionBoxState extends State<DescriptionBox> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return TitleBox(
      title: '简介',
      builder: (context) {
        final text = widget.description?.trim().isNotEmpty == true
            ? widget.description!
            : '暂无简介';
        final style = CupertinoTheme.of(context).textTheme.textStyle.copyWith(
          fontSize: 15,
          height: 1.5,
          color: CupertinoColors.label.resolveFrom(context),
        );
        return LayoutBuilder(
          builder: (context, constraints) {
            final measure = TextPainter(
              text: TextSpan(text: text, style: style),
              maxLines: 3,
              textDirection: Directionality.of(context),
              textScaler: MediaQuery.textScalerOf(context),
            )..layout(maxWidth: constraints.maxWidth);
            final overflows = measure.didExceedMaxLines;
            measure.dispose();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectionArea(
                  child: Text(
                    text,
                    style: style,
                    maxLines: _expanded ? null : 3,
                    overflow: _expanded
                        ? TextOverflow.visible
                        : TextOverflow.ellipsis,
                  ),
                ),
                if (overflows)
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(44, 44),
                    onPressed: () => setState(() => _expanded = !_expanded),
                    child: Text(
                      _expanded ? '收起简介' : '展开简介',
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}
