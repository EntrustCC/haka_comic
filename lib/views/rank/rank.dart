import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/network/http.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/providers/block_provider.dart';
import 'package:haka_comic/router/aware_page_wrapper.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/extension.dart';
import 'package:haka_comic/utils/log.dart';
import 'package:haka_comic/utils/request/request.dart';
import 'package:haka_comic/views/comics/common_tmi_list.dart';
import 'package:haka_comic/widgets/error_page.dart';
import 'package:haka_comic/widgets/ui_image.dart';

class Rank extends StatefulWidget {
  const Rank({super.key});

  @override
  State<Rank> createState() => _RankState();
}

class _RankState extends State<Rank> {
  @override
  Widget build(BuildContext context) {
    return RouteAwarePageWrapper(
      builder: (context, completed) {
        return DefaultTabController(
          length: 4,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('排行榜'),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(44),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(
                      left: AppTheme.pagePadding - 4,
                      right: AppTheme.pagePadding - 4,
                      bottom: 8,
                    ),
                    child: TabBar(
                      tabAlignment: TabAlignment.start,
                      isScrollable: true,
                      dividerColor: Colors.transparent,
                      indicatorSize: TabBarIndicatorSize.label,
                      indicatorColor: context.colorScheme.primary,
                      indicatorWeight: 2,
                      labelColor: context.colorScheme.primary,
                      unselectedLabelColor:
                          Theme.brightnessOf(context) == Brightness.dark
                          ? AppTheme.darkSecondaryLabel
                          : AppTheme.secondaryLabel,
                      labelStyle: AppTheme.rowTitle.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      unselectedLabelStyle: AppTheme.rowTitle,
                      labelPadding: const EdgeInsets.symmetric(horizontal: 12),
                      tabs: const [
                        Tab(height: 34, text: '日榜'),
                        Tab(height: 34, text: '周榜'),
                        Tab(height: 34, text: '月榜'),
                        Tab(height: 34, text: '骑士榜'),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            body: TabBarView(
              children: [
                ComicRank(
                  type: ComicRankType.H24,
                  isRouteAnimationCompleted: completed,
                ),
                ComicRank(
                  type: ComicRankType.D7,
                  isRouteAnimationCompleted: completed,
                ),
                ComicRank(
                  type: ComicRankType.D30,
                  isRouteAnimationCompleted: completed,
                ),
                const KnightRank(),
              ],
            ),
          ),
        );
      },
    );
  }
}

class ComicRank extends StatefulWidget {
  const ComicRank({
    super.key,
    required this.type,
    required this.isRouteAnimationCompleted,
  });

  final ComicRankType type;

  final bool isRouteAnimationCompleted;

  @override
  State<ComicRank> createState() => _ComicRankState();
}

class _ComicRankState extends State<ComicRank>
    with AutomaticKeepAliveClientMixin, RequestMixin {
  late final _handler = fetchComicRank.useRequest(
    defaultParams: ComicRankPayload(type: widget.type),
    onSuccess: (data, _) {
      Log.i('Fetch comic rank success', data.toString());
    },
    onError: (e, _) {
      Log.e('Fetch comic rank error', error: e);
    },
  );

  @override
  List<RequestHandler> registerHandler() => [_handler];

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return switch (_handler.state) {
      Success(:final data) => CommonTMIList(
        comics: context.filtered(data.comics),
      ),
      Error(:final error) => ErrorPage(
        errorMessage: error.toString(),
        onRetry: _handler.refresh,
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }

  @override
  bool get wantKeepAlive => true;
}

class KnightRank extends StatefulWidget {
  const KnightRank({super.key});

  @override
  State<KnightRank> createState() => _KnightRankState();
}

class _KnightRankState extends State<KnightRank> with RequestMixin {
  final _handler = fetchKnightRank.useRequest(
    onSuccess: (data) {
      Log.i('Fetch knight rank success', data.toString());
    },
    onError: (e) {
      Log.e('Fetch knight rank error', error: e);
    },
  );

  @override
  List<RequestHandler> registerHandler() => [_handler];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.brightnessOf(context) == Brightness.dark;
    return switch (_handler.state) {
      Success(:final data) => ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemBuilder: (context, index) {
          final user = data.users[index];
          return GestureDetector(
            onTap: () => context.push('/comics?ca=${user.id}'),
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.sectionInset,
                vertical: 10,
              ),
              child: Row(
                spacing: 12,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 名次。前三名用主色，其余中性灰。
                  SizedBox(
                    width: 22,
                    child: Text(
                      '${index + 1}',
                      textAlign: TextAlign.center,
                      style: AppTheme.rowTitle.copyWith(
                        fontWeight: FontWeight.w600,
                        color: index < 3
                            ? context.colorScheme.primary
                            : (isDark
                                  ? AppTheme.darkTertiaryLabel
                                  : AppTheme.tertiaryLabel),
                      ),
                    ),
                  ),
                  UiImage(
                    url: user.avatar?.url ?? '',
                    cacheKey: user.avatar?.cacheKey,
                    width: 44,
                    height: 44,
                    shape: .circle,
                  ),
                  Expanded(
                    child: Column(
                      spacing: 3,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                user.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.rowTitle.copyWith(
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            Text(
                              '${user.comicsUploaded}本',
                              style: AppTheme.caption.copyWith(
                                color: context.colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'Lv.${user.level} (${user.title})',
                          style: AppTheme.caption.copyWith(
                            color: isDark
                                ? AppTheme.darkSecondaryLabel
                                : AppTheme.secondaryLabel,
                          ),
                        ),
                        if (user.slogan.isNotEmpty)
                          Text(
                            user.slogan,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.caption.copyWith(
                              color: isDark
                                  ? AppTheme.darkTertiaryLabel
                                  : AppTheme.tertiaryLabel,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
        separatorBuilder: (_, _) => Padding(
          padding: const EdgeInsets.only(left: 94),
          child: Container(
            height: AppTheme.hairline,
            color: isDark ? AppTheme.darkSeparator : AppTheme.separator,
          ),
        ),
        itemCount: data.users.length,
      ),
      Error(:final error) => ErrorPage(
        errorMessage: error.toString(),
        onRetry: _handler.refresh,
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }
}
