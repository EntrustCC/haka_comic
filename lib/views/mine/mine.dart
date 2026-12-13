import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:haka_comic/views/home/navigation.dart';

export 'reading_library.dart' show FavoritePreview;

import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/providers/user_provider.dart';
import 'package:haka_comic/utils/request/request.dart';
import 'package:haka_comic/views/mine/mine_menu_row.dart';
import 'package:haka_comic/views/mine/profile.dart';
import 'package:haka_comic/views/mine/reading_library.dart';
import 'package:haka_comic/widgets/ios/ios_grouped_section.dart';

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
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            sliver: SliverList.list(
              children: [
                _ProfileHeader(state: state),
                const SizedBox(height: 28),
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
