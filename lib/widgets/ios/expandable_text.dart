import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/theme/app_theme.dart';

/// Only offer expansion when the text actually wraps past the visible lines.
class ExpandableText extends StatefulWidget {
  const ExpandableText(
    this.text, {
    super.key,
    required this.lines,
    this.selectable = false,
  });
  final String text;
  final int lines;
  final bool selectable;

  @override
  State<ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<ExpandableText> {
  bool _expanded = false;

  @override
  void didUpdateWidget(ExpandableText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) _expanded = false;
  }

  @override
  Widget build(BuildContext context) {
    final style = AppTheme.rowTitle.copyWith(
      color: Theme.of(context).colorScheme.onSurface,
      height: 1.48,
    );
    return LayoutBuilder(
      builder: (context, box) {
        final painter = TextPainter(
          text: TextSpan(
            text: widget.text,
            style: DefaultTextStyle.of(context).style.merge(style),
          ),
          maxLines: widget.lines,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          locale: Localizations.maybeLocaleOf(context),
        )..layout(maxWidth: box.maxWidth);
        final long = painter.didExceedMaxLines;
        painter.dispose();
        final collapsed = long && !_expanded;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.selectable && !collapsed)
              SelectableText(widget.text, style: style)
            else
              Text(
                widget.text,
                style: style,
                maxLines: collapsed ? widget.lines : null,
                overflow: collapsed
                    ? TextOverflow.ellipsis
                    : TextOverflow.visible,
              ),
            if (long)
              TextButton(
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(44, 44),
                  alignment: Alignment.centerLeft,
                ),
                onPressed: () => setState(() => _expanded = !_expanded),
                child: Text(collapsed ? '展开全文' : '收起'),
              ),
          ],
        );
      },
    );
  }
}
