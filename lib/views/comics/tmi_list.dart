import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/config/app_config.dart';
import 'package:haka_comic/views/settings/browse_mode.dart';

class TMIList extends StatelessWidget {
  const TMIList({
    super.key,
    this.controller,
    this.itemCount,
    required this.itemBuilder,
    this.pageSelectorBuilder,
    this.footerBuilder,
  });

  /// 滑动控制器
  final ScrollController? controller;

  final int? itemCount;

  final NullableIndexedWidgetBuilder itemBuilder;

  final Widget Function(BuildContext)? pageSelectorBuilder;

  final Widget Function(BuildContext)? footerBuilder;

  /// 简洁模式？
  bool get isSimpleMode => AppConf().comicBlockMode == ComicBlockMode.simple;

  double get scale => AppConf().scale;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final textSize = MediaQuery.textScalerOf(context).scale(14);
          final preferredWidth =
              (width <= 600
                  ? 130
                  : width <= 950
                  ? 135
                  : 140) *
              scale;
          final contentWidth = (width - 32).clamp(1.0, double.infinity);
          final spacing = isSimpleMode ? 12.0 : 16.0;
          final columns = isSimpleMode
              ? ((contentWidth + spacing) /
                        (preferredWidth.clamp(textSize * 4.5, double.infinity)))
                    .ceil()
                    .clamp(1, 12)
              : (width / (textSize > 21 ? 480 : 320)).floor().clamp(1, 3);
          final tileWidth = (contentWidth - spacing * (columns - 1)) / columns;
          final gridDelegate = SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 14,
            crossAxisSpacing: spacing,
            mainAxisExtent: isSimpleMode
                ? tileWidth * 1.4 + 8 + textSize * 2.8
                : 24 + MediaQuery.textScalerOf(context).scale(16) * 8,
          );

          return CustomScrollView(
            controller: controller,
            slivers: [
              if (pageSelectorBuilder != null) pageSelectorBuilder!(context),
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                sliver: SliverGrid.builder(
                  gridDelegate: gridDelegate,
                  itemBuilder: itemBuilder,
                  itemCount: itemCount,
                ),
              ),
              if (pageSelectorBuilder != null) pageSelectorBuilder!(context),
              if (footerBuilder != null) footerBuilder!(context),
            ],
          );
        },
      ),
    );
  }
}
