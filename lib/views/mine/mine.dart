import 'dart:io';

import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/views/mine/ios_mine_view.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:cc_comic/views/home/navigation.dart';

export 'reading_library.dart' show FavoritePreview;

import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/providers/user_provider.dart';
import 'package:cc_comic/utils/request/request.dart';
import 'package:cc_comic/views/mine/mine_menu_row.dart';
import 'package:cc_comic/views/mine/profile.dart';
import 'package:cc_comic/views/mine/reading_library.dart';
import 'package:cc_comic/widgets/ios/ios_grouped_section.dart';

class Mine extends StatefulWidget {
  const Mine({
    super.key,
    this.controller,
    this.scrollRequest = 0,
    this.bottomClearance = 0,
    this.isActive = true,
  });

  final ScrollController? controller;
  final int scrollRequest;
  final double bottomClearance;
  final bool isActive;

  @override
  State<Mine> createState() => _MineState();
}

class _MineState extends State<Mine> {
  @override
  void initState() {
    super.initState();
    if (AppConf.instance.isLogged) context.userReader.userHandler.run();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.userSelector((p) => p.userHandler.state);
    if (Platform.isIOS) return _nativeBody(context, state);
    return SafeArea(
      top: !usesHomeTabs(context),
      bottom: !usesHomeTabs(context),
      child: CustomScrollView(
        controller: widget.controller,
        slivers: [
          const HomeHeader(title: '我的', tab: HomeTab.mine),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            sliver: SliverList.list(
              children: [
                const IosGroupedSection(
                  header: '阅读资料库',
                  cornerRadius: 20,
                  children: [
                    HistoryComics(),
                    FavoritePreview(),
                    MineMenuRow(
                      title: '本地收藏夹',
                      icon: CupertinoIcons.folder,
                      route: '/local_favorites',
                    ),
                    MineMenuRow(
                      title: '我的下载',
                      icon: CupertinoIcons.arrow_down_to_line,
                      route: '/downloads',
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                const IosGroupedSection(
                  header: '我的活动',
                  cornerRadius: 20,
                  children: [
                    MineMenuRow(
                      title: '我的评论',
                      icon: CupertinoIcons.chat_bubble,
                      route: '/personal_comments',
                    ),
                    MineMenuRow(
                      title: '通知',
                      icon: CupertinoIcons.bell,
                      route: '/notifications',
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                _ProfileHeader(state: state),
                const SizedBox(height: 28),
                const IosGroupedSection(
                  header: '应用',
                  cornerRadius: 20,
                  children: [
                    MineMenuRow(
                      title: '设置',
                      icon: CupertinoIcons.gear,
                      route: '/settings',
                    ),
                    MineMenuRow(
                      title: '关于 cc comic',
                      icon: CupertinoIcons.info_circle,
                      route: '/about',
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

  Widget _nativeBody(
    BuildContext context,
    RequestState<UserProfileResponse> state,
  ) {
    final compact = usesHomeTabs(context);
    final signedIn = AppConf.instance.isLogged;
    return ColoredBox(
      color: CupertinoColors.systemGroupedBackground.resolveFrom(context),
      child: SafeArea(
        bottom: !compact,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (compact)
              const IosHomeNavigationHeader(tab: HomeTab.mine)
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Semantics(
                  header: true,
                  child: Text(
                    '我的',
                    style: CupertinoTheme.of(context)
                        .textTheme
                        .navLargeTitleTextStyle,
                  ),
                ),
              ),
            Expanded(
              child: MineHistoryCount(
                builder: (context, history, refreshHistory) {
                  Widget body(
                    MineCount favorites,
                    Future<void> Function()? refreshFavorites,
                  ) => IosMineView(
                    snapshot: IosMineSnapshot(
                      signedIn: signedIn,
                      profile: state,
                      history: history,
                      favorites: favorites,
                    ),
                    scrollRequest: widget.scrollRequest,
                    bottomClearance: widget.bottomClearance,
                    onAction: (action) async {
                      if (!mounted ||
                          !widget.isActive ||
                          ModalRoute.of(context)?.isCurrent == false) {
                        return;
                      }
                      final currentSignedIn = AppConf.instance.isLogged;
                      final profileRequest = context.userReader.userHandler;
                      switch (action) {
                        case IosMineAction.refresh:
                          await Future.wait([
                            refreshHistory(),
                            if (currentSignedIn) profileRequest.run(),
                            if (currentSignedIn && refreshFavorites != null)
                              refreshFavorites(),
                          ]);
                        case IosMineAction.retryProfile:
                          if (currentSignedIn) await profileRequest.run();
                        default:
                          final destination = action.destination(
                            signedIn: currentSignedIn,
                          );
                          if (destination != null) {
                            await context.push<void>(destination);
                          }
                      }
                    },
                  );
                  return signedIn
                      ? MineFavoriteCount(
                          builder: (_, count, refresh) => body(count, refresh),
                        )
                      : body(const MineCount(), null);
                },
              ),
            ),
          ],
        ),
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
      Error() => _ProfileStatus(
        onRetry: context.userReader.userHandler.refresh,
      ),
      _ => const _ProfileStatus(),
    };
  }
}

/// 加载和失败沿用资料卡尺寸，避免请求状态切换时整页跳动。
class _ProfileStatus extends StatelessWidget {
  const _ProfileStatus({this.onRetry});
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 112),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(
        context,
      ),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      children: [
        Icon(
          CupertinoIcons.person_crop_circle,
          size: 56,
          color: CupertinoColors.secondaryLabel.resolveFrom(context),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            onRetry == null ? '正在加载个人资料…' : '个人资料加载失败',
            style: const TextStyle(fontSize: 17),
          ),
        ),
        const SizedBox(width: 8),
        if (onRetry == null)
          const CupertinoActivityIndicator()
        else
          CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: onRetry,
            child: const Text('重试'),
          ),
      ],
    ),
  );
}
