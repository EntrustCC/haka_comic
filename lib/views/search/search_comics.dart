import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:cc_comic/mixin/pagination.dart';
import 'package:cc_comic/providers/block_provider.dart';
import 'package:cc_comic/providers/search_provider.dart';
import 'package:cc_comic/network/http.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/utils/log.dart';
import 'package:cc_comic/views/search/search_bar.dart';
import 'package:cc_comic/views/comics/comics_page.dart';
import 'package:cc_comic/widgets/error_page.dart';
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
    FocusScope.of(context).unfocus();
    _searchController.value = TextEditingValue(
      text: keyword,
      selection: TextSelection.collapsed(offset: keyword.length),
    );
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
      if (_loading) {
        return Center(
          child: Semantics(
            label: '正在搜索漫画',
            liveRegion: true,
            child: const CupertinoActivityIndicator(),
          ),
        );
      }
      return ErrorPage(
        errorMessage: '搜索失败，请检查网络连接',
        onRetry: () => _load(_requestedPage),
      );
    }
    final comics = context.filtered(data.docs);
    final emptyQuery = comics.isEmpty && data.pages <= 1;
    final summary = [
      '共 ${data.total} 部',
      _sortType.title,
      if (_categories.isNotEmpty)
        _categories.length == 1
            ? _categories.first
            : '${_categories.length} 个分类',
    ].join(' · ');
    return SafeArea(
      top: false,
      child: ComicsPage(
        comics: comics,
        loading: _loading,
        currentPage: data.page,
        pages: data.pages,
        pagination: pagination,
        summary: emptyQuery ? null : summary,
        emptyTitle: emptyQuery ? '没有找到“$_keyword”' : '暂无内容',
        emptyDetail: emptyQuery
            ? (data.docs.isEmpty ? '换个关键词或调整筛选条件' : '当前结果已被屏蔽')
            : null,
        emptyAction: emptyQuery && _categories.isNotEmpty
            ? TextButton(
                onPressed: () {
                  _categories = {};
                  _load(1);
                },
                child: const Text('清除分类筛选'),
              )
            : null,
        onPageChange: _load,
        onLoadMore: loadMore,
        onRetry: _error == null ? null : () => _load(_requestedPage),
        scrollController: pagination ? null : scrollController,
      ),
    );
  }
}
