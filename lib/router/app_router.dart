import 'package:go_router/go_router.dart';
import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/config/setup_config.dart';
import 'package:cc_comic/network/client.dart';
import 'package:cc_comic/network/models.dart' show Chapter, ComicSortType;
import 'package:cc_comic/router/build_side_sheet_route.dart';
import 'package:cc_comic/router/route_observer.dart';
import 'package:cc_comic/views/about/about.dart';
import 'package:cc_comic/views/comic_details/comic_details.dart';
import 'package:cc_comic/views/comic_details/downloader.dart';
import 'package:cc_comic/views/comics/comics.dart';
import 'package:cc_comic/views/download/background_downloader.dart';
import 'package:cc_comic/views/download/downloads_ui.dart';
import 'package:cc_comic/views/local_favorites/local_favorites.dart';
import 'package:cc_comic/views/notifications/notifications.dart';
import 'package:cc_comic/views/reader/providers/list_state_provider.dart';
import 'package:cc_comic/views/reader/providers/reader_provider.dart';
import 'package:cc_comic/views/reader/state/comic_state.dart';
import 'package:cc_comic/views/search/search_comics.dart';
import 'package:cc_comic/views/comments/comments.dart';
import 'package:cc_comic/views/comments/sub_comments.dart';
import 'package:cc_comic/views/home/home.dart';
import 'package:cc_comic/views/login/login.dart';
import 'package:cc_comic/views/login/register.dart';
import 'package:cc_comic/views/mine/comments.dart';
import 'package:cc_comic/views/mine/editor.dart';
import 'package:cc_comic/views/mine/favorites.dart';
import 'package:cc_comic/views/mine/history.dart';
import 'package:cc_comic/views/random/random.dart' show Random;
import 'package:cc_comic/views/rank/rank.dart';
import 'package:cc_comic/views/reader/reader.dart';
import 'package:cc_comic/views/search/search.dart';
import 'package:cc_comic/views/settings/api_settings.dart';
import 'package:cc_comic/views/settings/blacklist.dart';
import 'package:cc_comic/views/settings/block_settings.dart';
import 'package:cc_comic/views/settings/logs.dart';
import 'package:cc_comic/views/settings/proxy_settings.dart';
import 'package:cc_comic/views/settings/tag_block.dart';
import 'package:cc_comic/views/settings/visible_categories.dart';
import 'package:cc_comic/views/settings/settings.dart';
import 'package:cc_comic/views/settings/webdav.dart';
import 'package:cc_comic/views/settings/word_block.dart';
import 'package:provider/provider.dart';

// 路由配置
final GoRouter appRouter = GoRouter(
  observers: [routeObserver],
  navigatorKey: navigatorKey,
  redirect: (context, state) {
    final isLoggedIn = AppConf.instance.isLogged;
    final currentPath = state.matchedLocation; // 获取当前匹配的路由路径

    final allowPaths = [
      '/login',
      '/register',
      '/api_settings',
      '/proxy_settings',
    ];

    if (!isLoggedIn &&
        !allowPaths.any((path) => currentPath.startsWith(path))) {
      return '/login';
    }

    if (isLoggedIn && (currentPath == '/login' || currentPath == '/register')) {
      return '/';
    }

    return null;
  },
  routes: <RouteBase>[
    GoRoute(path: '/', builder: (_, _) => const Home()),
    GoRoute(path: '/login', builder: (_, _) => const Login()),
    GoRoute(path: '/register', builder: (_, _) => const Register()),
    GoRoute(
      path: '/comics',
      builder: (_, state) {
        return Comics(
          // 分类页标题固定显示“分类”，作者等列表沿用对应查询标题。
          navigationTitle: state.uri.queryParameters['c'] == null ? null : '分类',
          c: state.uri.queryParameters['c'],
          t: state.uri.queryParameters['t'],
          ca: state.uri.queryParameters['ca'],
          a: state.uri.queryParameters['a'],
          ct: state.uri.queryParameters['ct'],
        );
      },
    ),
    GoRoute(
      path: '/details/:id',
      builder: (_, state) => ComicDetails(id: state.pathParameters['id']!),
    ),
    ShellRoute(
      pageBuilder: (c, s, child) => buildDiscussionRoutePage(c, s, child),
      routes: [
        GoRoute(
          path: '/comment_thread',
          builder: (_, state) => SubCommentsPage.fromExtra(state.extra),
        ),
        GoRoute(
          path: '/comments/:id',
          builder: (_, state) => CommentsPage(
            id: state.pathParameters['id']!,
            autofocus: state.uri.queryParameters['write'] == '1',
            onFirstPage: state.extra is PreviewChanged
                ? state.extra as PreviewChanged
                : null,
          ),
          routes: [
            GoRoute(
              path: 'sub_comments',
              builder: (_, state) => SubCommentsPage.fromExtra(state.extra),
            ),
          ],
        ),
      ],
    ),
    GoRoute(path: '/search', builder: (_, _) => const Search()),
    GoRoute(path: '/settings', builder: (_, _) => const Settings()),
    GoRoute(
      path: '/search_comics',
      builder: (_, state) {
        return SearchComics(
          keyword: state.uri.queryParameters['keyword']!,
          sortType: _parseComicSortType(state.uri.queryParameters['sort']),
          categories:
              state.uri.queryParametersAll['categories']
                  ?.where((category) => category.isNotEmpty)
                  .toSet() ??
              const {},
        );
      },
    ),
    GoRoute(
      path: '/reader',
      builder: (_, s) {
        final state = s.extra as ComicState;
        return MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ReaderProvider(state: state)),
            ChangeNotifierProvider(create: (_) => ListStateProvider()),
          ],
          child: const Reader(),
        );
      },
    ),
    GoRoute(path: '/rank', builder: (_, _) => const Rank()),
    GoRoute(path: '/random', builder: (_, _) => const Random()),
    GoRoute(path: '/favorites', builder: (_, _) => const Favorites()),
    GoRoute(path: '/history', builder: (_, _) => const History()),
    GoRoute(path: '/downloads', builder: (_, _) => const Downloads()),
    ShellRoute(
      pageBuilder: (c, s, child) => buildDiscussionRoutePage(c, s, child),
      routes: [
        GoRoute(
          path: '/personal_comments',
          builder: (_, _) => const Comments(),
          routes: [
            GoRoute(
              path: 'sub_comments',
              builder: (_, state) => SubCommentsPage.fromExtra(state.extra),
            ),
          ],
        ),
      ],
    ),
    GoRoute(path: '/personal_editor', builder: (_, _) => const Editor()),
    ShellRoute(
      pageBuilder: (c, s, child) => buildSideSheetRoutePage(c, s, child),
      routes: [
        GoRoute(
          path: '/downloader',
          builder: (_, state) {
            final extra = state.extra as Map;
            final DownloadComic downloadComic =
                extra['downloadComic'] as DownloadComic;
            final chapters = extra['chapters'] as List<Chapter>;
            return Downloader(chapters: chapters, downloadComic: downloadComic);
          },
        ),
      ],
    ),
    GoRoute(path: '/about', builder: (_, _) => const About()),
    GoRoute(path: '/blacklist', builder: (_, _) => const Blacklist()),
    GoRoute(
      path: '/visible_categories',
      builder: (_, _) => const VisibleCategories(),
    ),
    GoRoute(path: '/webdav', builder: (_, _) => const WebDAV()),
    GoRoute(path: '/notifications', builder: (_, _) => const Notifications()),
    GoRoute(path: '/tag_block', builder: (_, _) => const TagBlock()),
    GoRoute(path: '/word_block', builder: (_, _) => const WordBlock()),
    GoRoute(
      path: '/local_favorites',
      builder: (_, _) => const LocalFavorites(),
    ),
    GoRoute(path: '/logs', builder: (_, _) => const Logs()),
    GoRoute(path: '/api_settings', builder: (_, _) => const ApiSettings()),
    GoRoute(path: '/proxy_settings', builder: (_, _) => ProxySettings()),
    GoRoute(path: '/block_settings', builder: (_, _) => const BlockSettings()),
  ],
);

/// 手动退出和并发 401 只处理一次，过期回调不能清除重新登录后的会话。
void logout({required int expectedRevision, GoRouter? router}) {
  final conf = AppConf.instance;
  if (!conf.isLogged || conf.sessionRevision != expectedRevision) return;
  conf.clearAuth();
  Client.cancelSessionRequests();
  (router ?? appRouter).go('/login');
}

ComicSortType _parseComicSortType(String? name) {
  return ComicSortType.values.firstWhere(
    (type) => type.name == name,
    orElse: () => ComicSortType.dd,
  );
}
