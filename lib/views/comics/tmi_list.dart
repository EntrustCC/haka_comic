import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart' show Scrollbar;
import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/views/comics/comics_list_item.dart';
import 'package:cc_comic/views/comics/simple_list_item.dart';
import 'package:cc_comic/views/settings/browse_mode.dart';

/// The comic shelf owns layout only. Routes supply data and their own actions.
class TMIList extends StatelessWidget {
  const TMIList({
    super.key,
    this.controller,
    this.itemCount,
    required this.itemBuilder,
    this.heading,
    this.summary,
    this.paging,
    this.footerBuilder,
    this.emptyTitle = '暂无内容',
    this.emptyDetail,
    this.emptyAction,
    this.showEmpty = true,
  });

  final ScrollController? controller;
  final int? itemCount;
  final NullableIndexedWidgetBuilder itemBuilder;
  final String? heading;
  final String? summary;
  final Widget? paging;
  final Widget Function(BuildContext)? footerBuilder;
  final String emptyTitle;
  final String? emptyDetail;
  final Widget? emptyAction;
  final bool showEmpty;

  @override
  Widget build(BuildContext context) {
    final simple = AppConf().comicBlockMode == ComicBlockMode.simple;
    final background = CupertinoColors.systemGroupedBackground.resolveFrom(
      context,
    );
    return ColoredBox(
      color: background,
      child: SafeArea(
        top: false,
        child: Scrollbar(
          controller: controller,
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            controller: controller,
            slivers: [
              if (heading != null || summary != null || paging != null)
                SliverToBoxAdapter(
                  child: _ShelfHeading(
                    heading: heading,
                    summary: summary,
                    paging: paging,
                  ),
                ),
              if (itemCount == 0) ...[
                if (showEmpty)
                  SliverToBoxAdapter(
                    child: ComicShelfEmpty(
                      title: emptyTitle,
                      detail: emptyDetail,
                      action: emptyAction,
                    ),
                  ),
              ] else
                SliverLayoutBuilder(
                  builder: (context, constraints) {
                    final wideInset = ((constraints.crossAxisExtent - 720) / 2)
                        .clamp(0.0, double.infinity)
                        .toDouble();
                    if (simple) {
                      return SliverPadding(
                        padding: EdgeInsets.symmetric(horizontal: wideInset),
                        sliver: ComicCoverGrid(
                          itemBuilder: itemBuilder,
                          itemCount: itemCount,
                        ),
                      );
                    }
                    return SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        wideInset + 20,
                        0,
                        wideInset + 20,
                        20,
                      ),
                      sliver: SliverList.builder(
                        itemCount: itemCount,
                        itemBuilder: (context, index) {
                          final child = itemBuilder(context, index);
                          if (child == null) return null;
                          final last = index == (itemCount ?? -1) - 1;
                          return DecoratedBox(
                            decoration: BoxDecoration(
                              color: CupertinoColors
                                  .secondarySystemGroupedBackground
                                  .resolveFrom(context),
                              borderRadius: BorderRadius.vertical(
                                top: index == 0
                                    ? const Radius.circular(18)
                                    : Radius.zero,
                                bottom: last
                                    ? const Radius.circular(18)
                                    : Radius.zero,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                child,
                                if (!last)
                                  Padding(
                                    padding: const EdgeInsetsDirectional.only(
                                      start: ComicsListItem.textInset,
                                      end: 16,
                                    ),
                                    child: SizedBox(
                                      height: 0.5,
                                      child: ColoredBox(
                                        color: CupertinoColors.separator
                                            .resolveFrom(context),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              if (footerBuilder != null) footerBuilder!(context),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShelfHeading extends StatelessWidget {
  const _ShelfHeading({this.heading, this.summary, this.paging});

  final String? heading;
  final String? summary;
  final Widget? paging;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 4,
                children: [
                  if (heading != null)
                    Semantics(
                      header: true,
                      liveRegion: true,
                      child: Text(
                        heading!,
                        style: TextStyle(
                          color: CupertinoColors.label.resolveFrom(context),
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  if (summary != null)
                    Text(
                      summary!,
                      style: TextStyle(
                        color: CupertinoColors.secondaryLabel.resolveFrom(
                          context,
                        ),
                        fontSize: 13,
                      ),
                    ),
                ],
              ),
              if (paging != null) ...[
                if (heading != null || summary != null)
                  const SizedBox(height: 8),
                paging!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class ComicShelfEmpty extends StatelessWidget {
  const ComicShelfEmpty({
    super.key,
    required this.title,
    this.detail,
    this.action,
  });

  final String title;
  final String? detail;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 48, 24, 16),
      child: Column(
        children: [
          ExcludeSemantics(
            child: Icon(CupertinoIcons.book, size: 29, color: secondary),
          ),
          const SizedBox(height: 12),
          Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: CupertinoColors.label.resolveFrom(context),
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (detail != null) ...[
            const SizedBox(height: 6),
            Text(
              detail!,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: secondary),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 8), action!],
        ],
      ),
    );
  }
}
