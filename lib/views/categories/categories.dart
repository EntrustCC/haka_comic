import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:haka_comic/views/categories/category_item.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/config/app_config.dart';
import 'package:haka_comic/network/http.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/utils/log.dart';
import 'package:haka_comic/utils/request/request.dart';
import 'package:haka_comic/views/categories/categories_view.dart';
import 'package:haka_comic/views/categories/category_navigation.dart';

class Categories extends StatefulWidget {
  const Categories({super.key, this.bottomClearance = 0});

  final double bottomClearance;

  @override
  State<Categories> createState() => _CategoriesState();
}

class _CategoriesState extends State<Categories> with RequestMixin {
  // 请求中继续展示现有分类，首次无数据时才进入加载视图。
  late final handler = fetchCategories.useRequest(
    onSuccess: (data) {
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
    final state = handler.state;
    final categories = state.data?.categories ?? const <Category>[];
    final visibleTitles = AppConf().visibleCategories;
    return CategoriesView(
      bottomClearance: widget.bottomClearance,
      loading: state.loading || state.idle,
      loadingFirstPage: state.shouldLoading && !state.hasData,
      error: state.error,
      onRetry: handler.refresh,
      shortcuts: visibleCategoryShortcuts(visibleTitles),
      categories: visibleCategoryItems(categories, visibleTitles),
      onOpenShortcut: (shortcut) => context.push(shortcut.route),
      onOpenCategory: (category) =>
          context.push(categoryComicsRoute(category.title)),
    );
  }
}
