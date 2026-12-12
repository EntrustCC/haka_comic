import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoActivityIndicator, CupertinoIcons;
import 'package:haka_comic/utils/extension.dart';
import 'package:haka_comic/mixin/pagination.dart';
import 'package:haka_comic/providers/block_provider.dart';
import 'package:haka_comic/providers/search_provider.dart';
import 'package:haka_comic/network/http.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/utils/log.dart';
import 'package:haka_comic/views/search/search_bar.dart';
import 'package:haka_comic/views/comics/common_pagination_footer.dart';
import 'package:haka_comic/views/comics/common_tmi_list.dart';
import 'package:haka_comic/views/comics/page_selector.dart';
import 'package:haka_comic/widgets/error_page.dart';
import 'package:provider/provider.dart';

class SearchComics extends StatefulWidget {
  const SearchComics({
    super.key,
    required this.keyword,
    this.sortType = ComicSortType.dd,
    this.categories = const {},
    this.fetch = searchComics,
  });

  final Future<SearchResponse> Function(SearchPayload) fetch;
  final String keyword;
  final ComicSortType sortType;
  final Set<String> categories;

  @override
  State<SearchComics> createState() => _SearchComicsState();
}

class _SearchComicsState extends State<SearchComics> with PaginationMixin {
  late final _searchController = TextEditingController(text: widget.keyword);
  late String _keyword = widget.keyword;
  late ComicSortType _sortType = widget.sortType;
  late Set<String> _categories = Set.of(widget.categories);
  SearchResponse? _result;
  Object? _error;
  bool _loading = false;
  int _request = 0;
  int _requestedPage = 1;

  @override
  void initState() {
    super.initState();
    _load(1);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Future<void> loadMore() async {
    final current = _result?.comics;
    if (_loading ||
        _error != null ||
        current == null ||
        current.page >= current.pages) {
      return;
    }
    await _load(current.page + 1);
  }

  Future<void> _load(int page) async {
    final request = ++_request;
    final append = !pagination && page > 1;
    setState(() {
      _requestedPage = page;
      _loading = true;
      _error = null;
      if (!append) _result = null;
    });
    try {
      final response = await widget.fetch(
        SearchPayload(
          keyword: _keyword,
          page: page,
          sort: _sortType,
          categories: _categories,
        ),
      );
      // 输入新关键词后，旧请求即使更晚返回也不能覆盖当前结果。
      if (!mounted || request != _request) return;
      setState(() {
        _result = append && _result != null
            ? response.copyWith.comics(
                docs: [..._result!.comics.docs, ...response.comics.docs],
              )
            : response;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || request != _request) return;
      Log.e('Search comics error', error: e);
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  void _submit(String value) {
    final keyword = value.trim();
    if (keyword.isEmpty) return;
    _searchController.text = keyword;
    _keyword = keyword;
    context.read<SearchProvider>().add(keyword);
    _load(1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: comicSearchBar(
        context,
        controller: _searchController,
        sort: _sortType,
        categories: _categories,
        onSubmitted: _submit,
        onFilter: ({required type, required categories}) {
          _sortType = type;
          _categories = categories;
          final draft = _searchController.text.trim();
          if (draft.isNotEmpty && draft != _keyword) {
            _submit(draft);
          } else {
            _searchController.text = _keyword;
            _load(1);
          }
        },
      ),
      body: _body(context),
    );
  }

  Widget _body(BuildContext context) {
    final data = _result?.comics;
    if (data == null) {
      if (_loading) return const Center(child: CupertinoActivityIndicator());
      return ErrorPage(
        errorMessage: '搜索失败，请检查网络连接',
        onRetry: () => _load(_requestedPage),
      );
    }
    final comics = context.filtered(data.docs);
    if (comics.isEmpty && data.pages <= 1) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                CupertinoIcons.search,
                size: 40,
                color: context.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 12),
              Text(
                '没有找到“$_keyword”',
                style: context.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                data.docs.isEmpty ? '换个关键词或调整筛选条件' : '当前结果已被屏蔽',
                textAlign: TextAlign.center,
              ),
              if (_categories.isNotEmpty)
                TextButton(
                  onPressed: () {
                    _categories = {};
                    _load(1);
                  },
                  child: const Text('清除分类筛选'),
                ),
            ],
          ),
        ),
      );
    }
    return CommonTMIList(
      controller: pagination ? null : scrollController,
      comics: comics,
      pageSelectorBuilder: pagination
          ? (context) => PageSelector(
              currentPage: data.page,
              pages: data.pages,
              onPageChange: _load,
            )
          : null,
      footerBuilder: pagination
          ? null
          : (context) {
              if (_error != null || (!_loading && data.page < data.pages)) {
                return SliverToBoxAdapter(
                  child: Center(
                    child: TextButton(
                      onPressed: () => _load(data.page + 1),
                      child: Text(_error == null ? '加载更多' : '加载失败，点按重试'),
                    ),
                  ),
                );
              }
              return CommonPaginationFooter(loading: _loading);
            },
    );
  }
}
