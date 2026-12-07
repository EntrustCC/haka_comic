import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoTabBar, BottomNavigationBarItem;
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/extension.dart';
import 'package:haka_comic/utils/ui.dart';

/// 底部标签栏。iOS 原生风格：无药丸指示器、无背景色块，
/// 仅靠图标填充/描边与主色区分选中态。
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
    final isDark = Theme.brightnessOf(context) == Brightness.dark;
    return CupertinoTabBar(
      currentIndex: selectedIndex,
      onTap: onDestinationSelected,
      activeColor: context.colorScheme.primary,
      inactiveColor: isDark
          ? AppTheme.darkSecondaryLabel
          : AppTheme.tertiaryLabel,
      iconSize: 26,
      height: 50,
      backgroundColor: isDark
          ? const Color(0xE61C1C1E)
          : const Color(0xE6F9F9F9),
      border: Border(
        top: BorderSide(
          color: isDark ? AppTheme.darkSeparator : AppTheme.separator,
          width: AppTheme.hairline,
        ),
      ),
      items: [
        BottomNavigationBarItem(
          icon: const Icon(Icons.grid_view_outlined),
          activeIcon: const Icon(Icons.grid_view_rounded),
          label: '分类',
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.person_outline),
          activeIcon: const Icon(Icons.person),
          label: '我的',
        ),
      ],
    );
  }

  Widget _buildDesktopNavigationMenu(BuildContext context) {
    final scheme = context.colorScheme;
    final isDark = Theme.brightnessOf(context) == Brightness.dark;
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
            left: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16.0),
                  child: Center(
                    child: Text(
                      'HaKa Comic',
                      style: AppTheme.title.copyWith(color: scheme.primary),
                    ),
                  ),
                ),
                _SideMenuItem(
                  selected: selectedIndex == 0,
                  icon: selectedIndex == 0
                      ? Icons.grid_view_rounded
                      : Icons.grid_view_outlined,
                  label: '分类',
                  onTap: () => onDestinationSelected(0),
                ),
                _SideMenuItem(
                  selected: selectedIndex == 1,
                  icon: selectedIndex == 1
                      ? Icons.person
                      : Icons.person_outline,
                  label: '我的',
                  onTap: () => onDestinationSelected(1),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    spacing: 4,
                    children: [
                      Divider(height: 16, indent: 16, endIndent: 16, color: sep),
                      _SideMenuItem(
                        selected: false,
                        icon: Icons.search,
                        label: '搜索',
                        onTap: () => context.push('/search'),
                      ),
                      _SideMenuItem(
                        selected: false,
                        icon: Icons.notifications_none,
                        label: '通知',
                        onTap: () => context.push('/notifications'),
                      ),
                      _SideMenuItem(
                        selected: false,
                        icon: Icons.settings_outlined,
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
    return UiMode.m1(context)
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
        child: SizedBox(
          height: AppTheme.rowHeight,
          child: Row(
            children: [
              const SizedBox(width: 12),
              Icon(icon, size: 19, color: fg),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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

/// 顶部导航栏。iOS 大标题：左对齐、34pt。
class AppHeaderBar extends StatelessWidget implements PreferredSizeWidget {
  const AppHeaderBar({super.key, required this.selectedIndex});

  final int selectedIndex;

  @override
  Widget build(BuildContext context) {
    final title = ['分类', '我的'][selectedIndex];
    final isCategory = title == '分类';
    final isDark = Theme.brightnessOf(context) == Brightness.dark;
    final labelColor = isDark ? AppTheme.darkLabel : AppTheme.label;
    final systemUiOverlayStyle = isDark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;

    return AppBar(
      title: Text(title, style: AppTheme.largeTitle.copyWith(color: labelColor)),
      centerTitle: false,
      titleSpacing: AppTheme.pagePadding,
      toolbarHeight: 52,
      backgroundColor: isCategory
          ? (isDark ? AppTheme.darkGroupedBackground : AppTheme.groupedBackground)
          : Colors.transparent,
      foregroundColor: labelColor,
      systemOverlayStyle: systemUiOverlayStyle,
      actions: [
        IconButton(
          onPressed: () => context.push('/search'),
          icon: const Icon(Icons.search, size: 24),
          color: context.colorScheme.primary,
          tooltip: '搜索',
        ),
        IconButton(
          onPressed: () => context.push('/notifications'),
          icon: const Icon(Icons.notifications_none, size: 24),
          color: context.colorScheme.primary,
          tooltip: '通知',
        ),
        IconButton(
          onPressed: () => context.push('/settings'),
          icon: const Icon(Icons.settings_outlined, size: 24),
          color: context.colorScheme.primary,
          tooltip: '设置',
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(52);
}
