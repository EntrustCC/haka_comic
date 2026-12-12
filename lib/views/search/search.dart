import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/providers/search_provider.dart';
import 'package:haka_comic/views/search/search_bar.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/views/search/hot_search_words.dart';
import 'package:haka_comic/views/search/search_history.dart';
import 'package:provider/provider.dart';

class Search extends StatefulWidget {
  const Search({super.key});

  @override
  State<Search> createState() => _SearchState();
}

class _SearchState extends State<Search> {
  final TextEditingController _searchController = TextEditingController();
  ComicSortType _sortType = ComicSortType.dd;
  Set<String> _categories = {};

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: comicSearchBar(
        context,
        controller: _searchController,
        autofocus: true,
        sort: _sortType,
        categories: _categories,
        onSubmitted: _openSearchComics,
        onFilter: _onFilter,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(
                AppTheme.pagePadding,
                12,
                AppTheme.pagePadding,
                32,
              ),
              children: [
                SearchHistory(onSearch: _openSearchComics),
                HotSearchWords(onSearch: _openSearchComics),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _onFilter({
    required Set<String> categories,
    required ComicSortType type,
  }) {
    setState(() {
      _sortType = type;
      _categories = categories;
    });
  }

  void _openSearchComics(String text) {
    final keyword = text.trim();
    if (keyword.isEmpty) return;
    FocusScope.of(context).unfocus();
    context.read<SearchProvider>().add(keyword);
    context.push(_buildSearchComicsLocation(keyword));
  }

  String _buildSearchComicsLocation(String keyword) {
    return Uri(
      path: '/search_comics',
      queryParameters: {
        'keyword': keyword,
        'sort': _sortType.name,
        if (_categories.isNotEmpty) 'categories': _categories.toList(),
      },
    ).toString();
  }
}
