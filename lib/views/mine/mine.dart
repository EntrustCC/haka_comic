import 'dart:async';

import 'package:haka_comic/views/home/navigation.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoIcons, CupertinoActivityIndicator;
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/network/http.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/providers/user_provider.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/database/history_helper.dart';
import 'package:haka_comic/utils/log.dart';
import 'package:haka_comic/utils/request/request.dart';
import 'package:haka_comic/views/mine/comic_preview_section.dart';
import 'package:haka_comic/views/mine/profile.dart';
import 'package:haka_comic/widgets/ios/ios_grouped_section.dart';
import 'package:haka_comic/widgets/ios/ios_list_tile.dart';

class Mine extends StatefulWidget {
  const Mine({super.key, this.controller});
  final ScrollController? controller;

  @override
  State<Mine> createState() => _MineState();
}

class _MineState extends State<Mine> {
  @override
  void initState() {
    super.initState();
    context.userReader.userHandler.run();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.userSelector((p) => p.userHandler.state);
    return SafeArea(
      top: !usesHomeTabs(context),
      bottom: !usesHomeTabs(context),
      child: CustomScrollView(
        controller: widget.controller,
        slivers: [
          const HomeHeader(title: '我的'),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            sliver: SliverList.list(
              children: [
                _ProfileHeader(state: state),
                const SizedBox(height: 8),
                const HistoryComics(),
                const FavoritePreview(),
                const SizedBox(height: AppTheme.sectionGap),
                const IosGroupedSection(
                  hasLeading: true,
                  dividerIndent: AppTheme.sectionInset + 29 + 12,
                  children: [
                    _MenuItem(
                      icon: CupertinoIcons.arrow_down_circle,
                      title: '我的下载',
                      route: '/downloads',
                    ),
                    _MenuItem(
                      icon: CupertinoIcons.chat_bubble,
                      title: '我的评论',
                      route: '/personal_comments',
                    ),
                    _MenuItem(
                      icon: CupertinoIcons.folder,
                      title: '本地收藏夹',
                      route: '/local_favorites',
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.sectionGap),
                const IosGroupedSection(
                  hasLeading: true,
                  dividerIndent: AppTheme.sectionInset + 29 + 12,
                  children: [
                    _MenuItem(
                      icon: CupertinoIcons.gear,
                      title: '设置',
                      route: '/settings',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.state});

  final RequestState<UserProfileResponse> state;

  @override
  Widget build(BuildContext context) {
    return switch (state) {
      Success(:final data) => ProFile(user: data.user),
      Error() => Center(
        child: TextButton.icon(
          onPressed: context.userReader.userHandler.refresh,
          icon: const Icon(CupertinoIcons.refresh),
          label: const Text('重新加载个人资料'),
        ),
      ),
      _ => const SizedBox(
        height: 96,
        child: Center(child: CupertinoActivityIndicator()),
      ),
    };
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.title,
    required this.route,
  });

  final IconData icon;
  final String title;
  final String route;

  @override
  Widget build(BuildContext context) {
    return IosListTile(
      title: title,
      leading: icon,
      onTap: () => context.push(route),
    );
  }
}

class HistoryComics extends StatefulWidget {
  const HistoryComics({super.key});

  @override
  State<HistoryComics> createState() => _HistoryComicsState();
}

class _HistoryComicsState extends State<HistoryComics> {
  final _helper = HistoryHelper();
  List<HistoryDoc> _comics = [];
  int? _comicsCount;

  bool _loading = true;
  Object? _error;
  int _request = 0;

  Future<void> _getHistory() async {
    final request = ++_request;
    try {
      final comics = await _helper.query(1);
      final count = await _helper.count();
      if (!mounted || request != _request) return;
      setState(() {
        _comics = comics;
        _comicsCount = count;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(() {
        _loading = false;
        _error = error;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _getHistory();
    _helper.addListener(_getHistory);
  }

  @override
  void dispose() {
    _helper.removeListener(_getHistory);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ComicSection(
      title: '最近浏览',
      emptyText: '浏览过的漫画会显示在这里',
      route: '/history',
      isEmpty: _comics.isEmpty,
      itemCount: _comics.length,
      isLoading: _loading,
      error: _error,
      onRetry: _getHistory,
      count: _comicsCount,
      itemBuilder: (context, index) {
        final item = _comics[index];
        return ComicItem(
          url: item.thumb.url,
          cacheKey: item.thumb.cacheKey,
          uid: item.uid,
          title: item.title,
        );
      },
    );
  }
}

class FavoritePreview extends StatelessWidget {
  const FavoritePreview({super.key, this.fetch = fetchFavoriteComics});

  final Future<ComicsResponse> Function(UserFavoritePayload) fetch;

  @override
  Widget build(BuildContext context) {
    final revision = context.userSelector((user) => user.favoritesRevision);
    // Replacing the request state also isolates late responses to the old list.
    return _FavoriteItems(key: ValueKey(revision), fetch: fetch);
  }
}

class _FavoriteItems extends StatefulWidget {
  const _FavoriteItems({super.key, required this.fetch});
  final Future<ComicsResponse> Function(UserFavoritePayload) fetch;

  @override
  State<_FavoriteItems> createState() => _FavoriteItemsState();
}

class _FavoriteItemsState extends State<_FavoriteItems> with RequestMixin {
  late final _handler = widget.fetch.useRequest(
    defaultParams: UserFavoritePayload(page: 1, sort: ComicSortType.dd),
    onSuccess: (data, _) =>
        Log.i('Fetch favorite comics success', data.toString()),
    onError: (e, _) => Log.e('Fetch favorite comics error', error: e),
  );

  @override
  List<RequestHandler> registerHandler() => [_handler];

  @override
  Widget build(BuildContext context) {
    final comics = _handler.state.data?.comics.docs ?? [];
    return ComicSection(
      title: '收藏漫画',
      emptyText: '点按漫画详情中的收藏，即可在这里查看',
      route: '/favorites',
      isEmpty: comics.isEmpty,
      isLoading: _handler.state.loading,
      error: _handler.state.error,
      onRetry: _handler.refresh,
      itemCount: comics.length,
      count: _handler.state.data?.comics.total,
      itemBuilder: (context, index) {
        final item = comics[index];
        return ComicItem(
          url: item.thumb.url,
          cacheKey: item.thumb.cacheKey,
          uid: item.uid,
          title: item.title,
        );
      },
    );
  }
}
