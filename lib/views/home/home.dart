import 'package:material_ui/material_ui.dart';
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

  final _controllers = [ScrollController(), ScrollController()];

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _select(int index) {
    if (index != _selectedIndex) {
      setState(() => _selectedIndex = index);
      return;
    }
    final controller = _controllers[index];
    if (!controller.hasClients) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      controller.jumpTo(0);
    } else {
      controller.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final compact = usesHomeTabs(context);
    final navigation = AppNavigationBar(
      selectedIndex: _selectedIndex,
      onDestinationSelected: _select,
    );
    return Scaffold(
      body: Row(
        children: [
          if (!compact) navigation,
          Expanded(
            key: const ValueKey('home-content'),
            child: IndexedStack(
              index: _selectedIndex,
              children: [
                for (var i = 0; i < _controllers.length; i++)
                  TickerMode(
                    enabled: _selectedIndex == i,
                    child: ExcludeFocus(
                      excluding: _selectedIndex != i,
                      child: i == 0
                          ? Categories(controller: _controllers[i])
                          : Mine(controller: _controllers[i]),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: compact ? navigation : null,
    );
  }
}
