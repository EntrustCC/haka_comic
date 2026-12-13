import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/widgets/ios/ios_page_scaffold.dart';
import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/utils/ui.dart';
import 'package:haka_comic/views/categories/categories.dart';
import 'package:haka_comic/views/home/navigation.dart';
import 'package:haka_comic/views/mine/mine.dart';
import 'package:haka_comic/widgets/ios/ios_home_bar.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int _selectedIndex = 0;

  void _selectTab(int index) {
    if (index != _selectedIndex) setState(() => _selectedIndex = index);
  }

  Widget _buildIosHome(BuildContext context) {
    final insets = MediaQuery.paddingOf(context);
    final bottomHeight = 64.0 + insets.bottom;
    final background = CupertinoColors.systemGroupedBackground.resolveFrom(
      context,
    );
    Widget nativeBar(IosHomeBarKind kind) => IosHomeBar(
      kind: kind,
      selectedIndex: _selectedIndex,
      onSelected: _selectTab,
      onAction: (route) => context.push(route),
    );
    return Scaffold(
      backgroundColor: background,
      body: Stack(
        children: [
          Positioned.fill(
            top: insets.top + 44,
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              removeBottom: true,
              child: IndexedStack(
                index: _selectedIndex,
                children: [
                  Categories(bottomClearance: bottomHeight),
                  Mine(bottomClearance: bottomHeight),
                ],
              ),
            ),
          ),
          Positioned(
            top: insets.top,
            left: insets.left,
            right: insets.right,
            height: 44,
            child: nativeBar(IosHomeBarKind.navigation),
          ),
          // 标签栏浮在内容之上，列表末尾单独预留空间以保证最后一行可点。
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: bottomHeight,
            child: nativeBar(IosHomeBarKind.tabs),
          ),
        ],
      ),
    );
  }

  Widget _buildAppNavigationBar() => AppNavigationBar(
    selectedIndex: _selectedIndex,
    onDestinationSelected: (int index) {
      setState(() {
        _selectedIndex = index;
      });
    },
  );

  @override
  Widget build(BuildContext context) {
    if (Platform.isIOS) return _buildIosHome(context);
    if (UiMode.m1(context)) {
      return Scaffold(
        body: IosPageScaffold(
          title: _selectedIndex == 0 ? '分类' : '我的',
          automaticallyImplyLeading: false,
          safeAreaBottom: false,
          trailing: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _HeaderAction(
                icon: CupertinoIcons.search,
                label: '搜索',
                route: '/search',
              ),
              _HeaderAction(
                icon: CupertinoIcons.bell,
                label: '通知',
                route: '/notifications',
              ),
              _HeaderAction(
                icon: CupertinoIcons.gear,
                label: '设置',
                route: '/settings',
              ),
            ],
          ),
          body: IndexedStack(
            index: _selectedIndex,
            children: const [Categories(), Mine()],
          ),
        ),
        bottomNavigationBar: _buildAppNavigationBar(),
      );
    }
    return Scaffold(
      extendBodyBehindAppBar: _selectedIndex == 1,
      body: Row(
        children: [
          if (!UiMode.m1(context)) _buildAppNavigationBar(),
          Expanded(
            child: IndexedStack(
              index: _selectedIndex,
              children: const [Categories(), Mine()],
            ),
          ),
        ],
      ),
      bottomNavigationBar: UiMode.m1(context) ? _buildAppNavigationBar() : null,
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    required this.icon,
    required this.label,
    required this.route,
  });
  final IconData icon;
  final String label;
  final String route;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: () => context.push(route),
      child: SizedBox.square(dimension: 44, child: Icon(icon, size: 22)),
    ),
  );
}
