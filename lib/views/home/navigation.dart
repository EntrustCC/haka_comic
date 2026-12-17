import 'dart:io';

import 'package:cc_comic/widgets/ios/ios_home_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoTabBar,
        BottomNavigationBarItem,
        CupertinoIcons,
        CupertinoSliverNavigationBar;
import 'package:go_router/go_router.dart';
import 'package:cc_comic/theme/app_theme.dart';
import 'package:cc_comic/utils/extension.dart';
import 'package:cc_comic/widgets/ios/transparency.dart';

/// 旋转手机时保持原来的标签栏，避免切换布局挤压内容。
bool usesHomeTabs(BuildContext context) =>
    MediaQuery.sizeOf(context).shortestSide <= 600;

bool useIosHomeOverlay(BuildContext context) =>
    Platform.isIOS && usesHomeTabs(context);

/// UIKit owns the bar and its appearance. Only its compact height plus the
/// physical home-indicator area is interactive; the list remains edge to edge.
double iosHomeTabOverlayHeight(BuildContext context) =>
    50 + MediaQuery.viewPaddingOf(context).bottom;

/// 底部标签栏：iOS 由 UIKit 渲染，其他平台保留既有适配。
class AppNavigationBar extends StatelessWidget {
  const AppNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  static const double _kDesktopNavigationWidth = 200;

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  Widget _buildMobileNavigationBar(BuildContext context) {
    if (Platform.isIOS) {
      return SizedBox(
        height: iosHomeTabOverlayHeight(context),
        child: IosHomeBar(
          kind: IosHomeBarKind.tabs,
          selectedIndex: selectedIndex,
          onSelected: onDestinationSelected,
          onAction: (route) => context.push(route),
        ),
      );
    }
    final isDark = context.brightness == Brightness.dark;
    return CupertinoTabBar(
      currentIndex: selectedIndex,
      onTap: onDestinationSelected,
      activeColor: context.colorScheme.primary,
      inactiveColor: isDark
          ? AppTheme.darkSecondaryLabel
          : AppTheme.secondaryLabel,
      iconSize: 26,
      height:
          50 +
          (MediaQuery.textScalerOf(context).scale(11) - 11).clamp(0.0, 20.0),
      backgroundColor: ReduceTransparency.of(context)
          ? context.colorScheme.surface
          : null,
      border: Border(
        top: BorderSide(
          color: isDark ? AppTheme.darkSeparator : AppTheme.separator,
          width: AppTheme.hairline,
        ),
      ),
      items: [
        const BottomNavigationBarItem(
          icon: Icon(CupertinoIcons.square_grid_2x2),
          activeIcon: Icon(CupertinoIcons.square_grid_2x2_fill),
          label: '分类',
        ),
        const BottomNavigationBarItem(
          icon: Icon(CupertinoIcons.person),
          activeIcon: Icon(CupertinoIcons.person_fill),
          label: '我的',
        ),
      ],
    );
  }

  Widget _buildDesktopNavigationMenu(BuildContext context) {
    final scheme = context.colorScheme;
    final isDark = context.brightness == Brightness.dark;
    final sep = isDark ? AppTheme.darkSeparator : AppTheme.separator;
    return SizedBox(
      width: _kDesktopNavigationWidth,
      child: Material(
        color: scheme.surface,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              right: BorderSide(color: sep, width: AppTheme.hairline),
            ),
          ),
          child: SafeArea(
            right: false,
            child: ListView(
              padding: const EdgeInsets.only(bottom: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16.0),
                  child: Center(
                    child: Text(
                      'cc Comic',
                      style: AppTheme.title.copyWith(color: scheme.primary),
                    ),
                  ),
                ),
                _SideMenuItem(
                  selected: selectedIndex == 0,
                  icon: selectedIndex == 0
                      ? CupertinoIcons.square_grid_2x2_fill
                      : CupertinoIcons.square_grid_2x2,
                  label: '分类',
                  onTap: () => onDestinationSelected(0),
                ),
                _SideMenuItem(
                  selected: selectedIndex == 1,
                  icon: selectedIndex == 1
                      ? CupertinoIcons.person_fill
                      : CupertinoIcons.person,
                  label: '我的',
                  onTap: () => onDestinationSelected(1),
                ),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    spacing: 4,
                    children: [
                      Divider(
                        height: 16,
                        indent: 16,
                        endIndent: 16,
                        color: sep,
                      ),
                      _SideMenuItem(
                        selected: false,
                        icon: CupertinoIcons.search,
                        label: '搜索',
                        onTap: () => context.push('/search'),
                      ),
                      _SideMenuItem(
                        selected: false,
                        icon: CupertinoIcons.bell,
                        label: '通知',
                        onTap: () => context.push('/notifications'),
                      ),
                      _SideMenuItem(
                        selected: false,
                        icon: CupertinoIcons.gear,
                        label: '设置',
                        onTap: () => context.push('/settings'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return usesHomeTabs(context)
        ? _buildMobileNavigationBar(context)
        : _buildDesktopNavigationMenu(context);
  }
}

class _SideMenuItem extends StatelessWidget {
  const _SideMenuItem({
    required this.selected,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final fg = selected ? scheme.primary : scheme.onSurface;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 1),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.sectionRadius),
        hoverColor: scheme.primary.withValues(alpha: 0.06),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppTheme.rowHeight),
          child: Row(
            children: [
              const SizedBox(width: 12),
              Icon(icon, size: 19, color: fg),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  label,
                  style: AppTheme.rowTitle.copyWith(
                    color: fg,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum HomeTab { categories, mine }

/// 两个主页面各自保留滚动位置，原生菜单跟随页面而非按钮可见性。
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.title,
    this.showSettings = false,
    this.tab = HomeTab.categories,
  });

  final HomeTab tab;

  final String title;
  final bool showSettings;

  @override
  Widget build(BuildContext context) {
    if (!usesHomeTabs(context)) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: AppTheme.largeTitle.copyWith(
                color: context.colorScheme.onSurface,
              ),
            ),
          ),
        ),
      );
    }
    if (Platform.isIOS) {
      return SliverAppBar(
        pinned: true,
        automaticallyImplyLeading: false,
        toolbarHeight: 44,
        titleSpacing: 0,
        title: IosHomeNavigationHeader(tab: tab),
      );
    }
    Widget action(IconData icon, String label, String path) => IconButton(
      tooltip: label,
      constraints: const BoxConstraints.tightFor(width: 44, height: 44),
      color: context.colorScheme.primary,
      icon: Icon(icon, size: 22),
      onPressed: () => context.push(path),
    );
    return CupertinoSliverNavigationBar(
      leading: Material(
        type: MaterialType.transparency,
        child: action(CupertinoIcons.search, '搜索', '/search'),
      ),
      automaticallyImplyLeading: false,
      automaticallyImplyTitle: false,
      transitionBetweenRoutes: false,
      largeTitle: Text(title),
      middle: Text(title),
      alwaysShowMiddle: false,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      border: null,
      trailing: Material(
        type: MaterialType.transparency,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            action(CupertinoIcons.bell, '通知', '/notifications'),
            if (showSettings) action(CupertinoIcons.gear, '设置', '/settings'),
          ],
        ),
      ),
    );
  }
}

class IosHomeNavigationHeader extends StatelessWidget {
  const IosHomeNavigationHeader({super.key, required this.tab});
  final HomeTab tab;

  @override
  Widget build(BuildContext context) {
    final allowed = switch (tab) {
      HomeTab.categories => const {
        '/search',
        '/notifications',
        '/visible_categories',
        '/settings',
      },
      HomeTab.mine => const {
        '/search',
        '/notifications',
        '/history',
        '/downloads',
        '/settings',
      },
    };
    return SizedBox(
      height: 44,
      child: IosHomeBar(
        kind: IosHomeBarKind.navigation,
        selectedIndex: tab.index,
        onSelected: (_) {},
        onAction: (route) {
          if (allowed.contains(route)) context.push(route);
        },
      ),
    );
  }
}
