import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoIcons, CupertinoSliverNavigationBar;
import 'package:material_ui/material_ui.dart';
import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/network/proxy_config.dart';
import 'package:cc_comic/network/utils.dart' show Api;
import 'package:go_router/go_router.dart' hide Block;
import 'package:cc_comic/theme/app_theme.dart';
import 'package:cc_comic/utils/common.dart';
import 'package:cc_comic/utils/extension.dart';
import 'package:cc_comic/views/settings/app_icon.dart';
import 'package:cc_comic/views/settings/auth.dart';
import 'package:cc_comic/views/settings/browse_mode.dart';
import 'package:cc_comic/views/settings/change_image_quality.dart';
import 'package:cc_comic/views/settings/change_password.dart';
import 'package:cc_comic/views/settings/clear_cache.dart';
import 'package:cc_comic/views/settings/comic_block_scale.dart';
import 'package:cc_comic/views/settings/download_path.dart';
import 'package:cc_comic/views/settings/logout.dart';
import 'package:cc_comic/views/settings/ios_app_settings.dart';
import 'package:cc_comic/views/settings/pager.dart';
import 'package:cc_comic/views/settings/theme.dart' as t;
import 'package:cc_comic/views/settings/theme_color.dart';
import 'package:cc_comic/views/settings/widgets/block.dart';
import 'package:cc_comic/views/settings/widgets/menu_list_tile.dart';

class Settings extends StatefulWidget {
  const Settings({super.key});

  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  Future<void> _open(String path) async {
    await context.push(path);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final conf = AppConf();
    final background = Theme.of(context).scaffoldBackgroundColor;
    if (Platform.isIOS) {
      return Scaffold(
        backgroundColor: background,
        body: SafeArea(child: IosAppSettings(onOpen: _open)),
      );
    }
    final visible = conf.visibleCategories;
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        top: false,
        bottom: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            CupertinoSliverNavigationBar(
              automaticallyImplyLeading: false,
              automaticallyImplyTitle: false,
              transitionBetweenRoutes: false,
              backgroundColor: background,
              border: null,
              largeTitle: const Text('设置'),
              alwaysShowMiddle: false,
              middle: const Text('设置'),
              leading: Material(
                type: MaterialType.transparency,
                child: IconButton(
                  tooltip: '返回',
                  icon: const Icon(CupertinoIcons.back, size: 22),
                  color: context.colorScheme.primary,
                  onPressed: () => Navigator.maybePop(context),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SafeArea(
                top: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppTheme.pagePadding,
                        8,
                        AppTheme.pagePadding,
                        32,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 26,
                        children: [
                          Block(
                            title: '外观',
                            children: [
                              const t.Theme(),
                              const ThemeColor(),
                              if (isAndroid) const AppIcon(),
                            ],
                          ),
                          Block(
                            title: '浏览与阅读',
                            children: [
                              const ChangeImageQuality(),
                              BrowseMode(
                                onChanged: (mode) =>
                                    setState(() => conf.comicBlockMode = mode),
                              ),
                              if (conf.comicBlockMode == ComicBlockMode.simple)
                                const ComicBlockScale(),
                              const Pager(),
                              MenuListTile.withAction(
                                icon: CupertinoIcons.square_grid_2x2,
                                title: '首页分类',
                                value: visible.isEmpty
                                    ? '全部'
                                    : '已选 ${visible.length} 项',
                                onTap: () => _open('/visible_categories'),
                              ),
                              MenuListTile.withAction(
                                icon: CupertinoIcons.hand_raised,
                                title: '内容屏蔽',
                                onTap: () => _open('/block_settings'),
                              ),
                            ],
                          ),
                          Block(
                            title: '网络与存储',
                            children: [
                              MenuListTile.withAction(
                                icon: CupertinoIcons.globe,
                                title: 'API 服务器',
                                value: conf.api == Api.picacomic
                                    ? '官方直连'
                                    : 'CDN 中转',
                                onTap: () => _open('/api_settings'),
                              ),
                              MenuListTile.withAction(
                                icon: CupertinoIcons.wifi,
                                title: 'SOCKS5 代理',
                                value: conf.proxyConfig.mode == ProxyMode.socks5
                                    ? '已开启'
                                    : '已关闭',
                                onTap: () => _open('/proxy_settings'),
                              ),
                              if (!isIOS) const DownloadPathSetting(),
                              MenuListTile.withAction(
                                icon: CupertinoIcons.cloud_upload,
                                title: 'WebDAV 备份',
                                onTap: () => _open('/webdav'),
                              ),
                              const ClearCache(),
                            ],
                          ),
                          const Block(
                            title: '账号与隐私',
                            children: [Auth(), ChangePassword()],
                          ),
                          Block(
                            title: '其他',
                            children: [
                              MenuListTile.withAction(
                                icon: CupertinoIcons.doc_text,
                                title: '日志',
                                onTap: () => _open('/logs'),
                              ),
                              MenuListTile.withAction(
                                icon: CupertinoIcons.info_circle,
                                title: '关于',
                                onTap: () => _open('/about'),
                              ),
                            ],
                          ),
                          const Block(children: [Logout()]),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
