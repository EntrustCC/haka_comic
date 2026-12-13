import 'package:cupertino_ui/cupertino_ui.dart';

class TitleBox extends StatelessWidget {
  const TitleBox({
    super.key,
    required this.title,
    required this.builder,
    this.actions = const [],
  });

  final String title;
  final WidgetBuilder builder;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 8,
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Semantics(
              header: true,
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: CupertinoColors.label.resolveFrom(context),
                ),
              ),
            ),
            const Spacer(),
            ...actions,
          ],
        ),
        Builder(builder: builder),
      ],
    );
  }
}
