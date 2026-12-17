import 'dart:io';

import 'package:cc_comic/views/categories/ios_discovery_view.dart';
import 'package:cc_comic/views/home/continue_reading.dart';
import 'package:cc_comic/views/categories/category_item.dart';
import 'package:cc_comic/views/categories/category_navigation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/network/http.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/theme/app_theme.dart';
import 'package:cc_comic/utils/extension.dart';
import 'package:cc_comic/utils/log.dart';
import 'package:cc_comic/utils/request/request.dart';
import 'package:cc_comic/views/comments/comments.dart' show messageBoardId;
import 'package:cc_comic/views/home/navigation.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoActivityIndicator,
        CupertinoColors,
        CupertinoTheme,
        CupertinoSliverRefreshControl,
        CupertinoIcons;
import 'package:cc_comic/router/route_observer.dart';
import 'package:go_router/go_router.dart';
import 'package:cc_comic/widgets/ui_image.dart';

class Categories extends StatefulWidget {
  const Categories({
    super.key,
    this.controller,
    this.fetch = fetchCategories,
    this.leadingContent,
    this.bottomClearance = 0,
    this.scrollRequest = 0,
    this.isActive = true,
  });
  final Widget? leadingContent;
  final double bottomClearance;
  final int scrollRequest;
  final bool isActive;
  final Future<CategoriesResponse> Function() fetch;
  final ScrollController? controller;

  @override
  State<Categories> createState() => _CategoriesState();
}

const extraMenus = [
  {"title": "排行榜", "path": "/rank", "icon": "assets/images/leaderboard.jpg"},
  {
    "title": "留言板",
    "path": "/comments/$messageBoardId",
    "icon": "assets/images/forum.jpg",
  },
  {"title": "最近更新", "path": "/comics", "icon": "assets/images/latest.jpg"},
  {"title": "随机本子", "path": "/random", "icon": "assets/images/random.jpg"},
];

class _CategoriesState extends State<Categories> with RequestMixin, RouteAware {
  ModalRoute<void>? _route;
  CategoriesResponse? _lastLoaded;

  Future<void> _refresh() async {
    if (!handler.state.loading) await handler.run();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of<void>(context);
    if (route == _route) return;
    routeObserver.unsubscribe(this);
    _route = route;
    if (route != null) routeObserver.subscribe(this, route);
  }

  @override
  void didPopNext() => setState(() {});

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    super.dispose();
  }

  late final handler = widget.fetch.useRequest(
    onSuccess: (data) {
      _lastLoaded = data;
      Log.i('Fetch categories success', data);
    },
    onError: (e) {
      Log.e('Fetch categories failed', error: e);
    },
  );

  @override
  List<RequestHandler> registerHandler() => [handler];

  @override
  Widget build(BuildContext context) {
    final allowed = AppConf().visibleCategories;
    bool visible(String name) => allowed.isEmpty || allowed.contains(name);
    final shortcuts = extraMenus
        .where((item) => visible(item['title']!))
        .toList();
    final available = _lastLoaded?.categories ?? const <Category>[];
    final refreshFailed = handler.state.hasError && available.isNotEmpty;
    final categories = available.where((item) => visible(item.title)).toList();
    final hidden = available.isNotEmpty && categories.isEmpty;
    if (Platform.isIOS) return _nativeHome(context, allowed, available);
    return SafeArea(
      top: !usesHomeTabs(context),
      bottom: !usesHomeTabs(context),
      child: CustomScrollView(
        controller: widget.controller,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          const HomeHeader(title: '分类', showSettings: true),
          CupertinoSliverRefreshControl(onRefresh: _refresh),
          if (widget.leadingContent case final Widget content)
            SliverToBoxAdapter(child: content),
          if (shortcuts.isNotEmpty)
            SliverToBoxAdapter(child: _Shortcuts(items: shortcuts)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 8, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        '浏览分类',
                        style: AppTheme.title.copyWith(
                          fontSize: 21,
                          color: context.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.push('/visible_categories'),
                    child: const Text('编辑'),
                  ),
                ],
              ),
            ),
          ),
          if (refreshFailed)
            SliverToBoxAdapter(
              child: Center(
                child: TextButton.icon(
                  icon: const Icon(CupertinoIcons.refresh, size: 17),
                  label: const Text('刷新失败，轻点重试'),
                  onPressed: _refresh,
                ),
              ),
            ),
          if (hidden ||
              (handler.state.hasError && !refreshFailed) ||
              (handler.state is Success && categories.isEmpty))
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Text(
                      handler.state.hasError && !refreshFailed
                          ? '分类加载失败'
                          : hidden
                          ? '没有可显示的分类'
                          : '暂时没有分类',
                    ),
                    TextButton(
                      onPressed: hidden
                          ? () => context.push('/visible_categories')
                          : handler.refresh,
                      child: Text(hidden ? '选择分类' : '重新加载'),
                    ),
                  ],
                ),
              ),
            )
          else if (handler.state.loading && _lastLoaded == null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Semantics(
                  label: '正在加载分类',
                  child: const CupertinoActivityIndicator(),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              sliver: SliverLayoutBuilder(
                builder: (context, constraints) {
                  final textSize = MediaQuery.textScalerOf(context).scale(14);
                  final width = constraints.crossAxisExtent;
                  final columns = ((width + 12) / (80 + textSize * 1.6))
                      .floor()
                      .clamp(1, 10);
                  final side = (width - (columns - 1) * 12) / columns;
                  return SliverGrid.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 10,
                      mainAxisExtent: side + 8 + textSize * 2.8,
                    ),
                    itemCount: categories.length,
                    itemBuilder: (context, index) {
                      final item = categories[index];
                      return Semantics(
                        button: true,
                        child: InkWell(
                          key: ValueKey(item.title),
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => context.push(
                            Uri(
                              path: '/comics',
                              queryParameters: {'c': item.title},
                            ).toString(),
                          ),
                          child: Column(
                            children: [
                              SizedBox.square(
                                dimension: side,
                                child: UiImage(
                                  url: item.thumb.url,
                                  cacheKey: item.thumb.cacheKey,
                                  filterQuality: FilterQuality.medium,
                                  cacheWidth: side.ceil(),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                item.title,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.subhead.copyWith(
                                  fontWeight: FontWeight.w500,
                                  color: context.colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _nativeHome(
    BuildContext context,
    List<String> allowed,
    List<Category> available,
  ) {
    final compact = usesHomeTabs(context);
    final shortcuts = visibleCategoryShortcuts(allowed);
    final categories = visibleCategoryItems(available, allowed);
    return ColoredBox(
      color: CupertinoColors.systemGroupedBackground.resolveFrom(context),
      child: SafeArea(
        bottom: !compact,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (compact)
              const IosHomeNavigationHeader(tab: HomeTab.categories)
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Semantics(
                  header: true,
                  child: Text(
                    '分类',
                    style: CupertinoTheme.of(context)
                        .textTheme
                        .navLargeTitleTextStyle,
                  ),
                ),
              ),
            Expanded(
              child: ContinueReadingSection(
                builder: (context, resume) => IosDiscoveryView(
                  snapshot: IosDiscoverySnapshot(
                    resume: resume,
                    shortcuts: shortcuts,
                    categories: categories,
                    loadingFirstPage:
                        handler.state.shouldLoading && _lastLoaded == null,
                    loadFailed: handler.state.hasError,
                    allCategoriesHidden:
                        available.isNotEmpty && categories.isEmpty,
                  ),
                  bottomClearance: widget.bottomClearance,
                  scrollRequest: widget.scrollRequest,
                  onAction: (action) async {
                    if (!mounted ||
                        !widget.isActive ||
                        _route?.isCurrent == false) {
                      return;
                    }
                    if (action is! Map<Object?, Object?>) return;
                    final type = action['kind'];
                    switch (type) {
                      case 'refresh':
                        await Future.wait([_refresh(), resume.refresh()]);
                      case 'retry':
                        await _refresh();
                      case 'resume':
                        await resume.resume();
                      case 'resumeDetails':
                        await resume.details();
                      default:
                        final route = discoveryNativeRoute(
                          action,
                          shortcuts,
                          categories,
                        );
                        if (route != null) {
                          await context.push<void>(route);
                        }
                    }
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Shortcuts extends StatelessWidget {
  const _Shortcuts({required this.items});
  final List<Map<String, String>> items;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final font = MediaQuery.textScalerOf(context).scale(14);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
      child: Material(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: LayoutBuilder(
          builder: (context, box) {
            final fits = box.maxWidth >= items.length * (font * 4 + 12);
            final columns = fits
                ? items.length
                : (box.maxWidth >= (font * 4 + 12) * 2 ? 2 : 1);
            return Wrap(
              children: [
                for (final item in items)
                  SizedBox(
                    width: box.maxWidth / columns,
                    child: Semantics(
                      button: true,
                      child: InkWell(
                        onTap: () => context.push(item['path']!),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 4,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(11),
                                child: Image.asset(
                                  item['icon']!,
                                  width: 44,
                                  height: 44,
                                  fit: BoxFit.cover,
                                  excludeFromSemantics: true,
                                ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                item['title']!,
                                textAlign: TextAlign.center,
                                style: AppTheme.subhead.copyWith(
                                  fontWeight: FontWeight.w500,
                                  color: colors.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
