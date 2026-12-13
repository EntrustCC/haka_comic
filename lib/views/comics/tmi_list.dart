import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/config/app_config.dart';
import 'package:haka_comic/views/settings/browse_mode.dart';
import 'package:haka_comic/widgets/empty.dart';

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
          final gridDelegate = isSimpleMode
              ? SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent:
                      (width <= 600
                          ? 130
                          : width > 600 && width <= 950
                          ? 135
                          : 140) *
                      scale,
                  mainAxisSpacing: 2,
                  crossAxisSpacing: 3,
                  childAspectRatio: 1 / 1.66,
                )
              : SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: width <= 600
                      ? width
                      : width > 600 && width <= 950
                      ? width / 2
                      : width / 3,
                  mainAxisSpacing: 5,
                  crossAxisSpacing: 5,
                  childAspectRatio: 2.5,
                );

          return Scrollbar(
            controller: controller,
            child: CustomScrollView(
              controller: controller,
              slivers: [
                if (pageSelectorBuilder != null) pageSelectorBuilder!(context),
                // 屏蔽筛选可能让当前页为空；保留分页和加载入口以便继续浏览。
                if (itemCount == 0)
                  const SliverToBoxAdapter(child: Empty())
                else if (isSimpleMode)
                  SliverGrid.builder(
                    gridDelegate: gridDelegate,
                    itemBuilder: itemBuilder,
                    itemCount: itemCount,
                  )
                else
                  SliverList.separated(
                    itemBuilder: itemBuilder,
                    itemCount: itemCount,
                    separatorBuilder: (context, index) =>
                        const _BookSeparator(),
                  ),
                if (pageSelectorBuilder != null) pageSelectorBuilder!(context),
                if (footerBuilder != null) footerBuilder!(context),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _BookSeparator extends StatelessWidget {
  const _BookSeparator();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 90),
      child: Container(
        height: 0.5,
        color: CupertinoColors.separator.resolveFrom(context),
      ),
    );
  }
}
