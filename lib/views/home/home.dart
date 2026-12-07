import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/widgets/ios/ios_page_scaffold.dart';
import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/utils/ui.dart';
import 'package:haka_comic/views/categories/categories.dart';
import 'package:haka_comic/views/home/navigation.dart';
import 'package:haka_comic/views/mine/mine.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int _selectedIndex = 0;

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
