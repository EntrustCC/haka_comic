import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:cc_comic/views/categories/categories.dart';
import 'package:cc_comic/views/home/navigation.dart';
import 'package:cc_comic/views/home/continue_reading.dart';
import 'package:cc_comic/views/mine/mine.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int _selectedIndex = 0;
  final _nativeScrollRequests = [0, 0];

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
    if (Platform.isIOS) {
      setState(() => _nativeScrollRequests[index]++);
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
    final overlaysContent = useIosHomeOverlay(context);
    final bottomClearance = overlaysContent
        ? iosHomeTabOverlayHeight(context)
        : 0.0;
    final navigation = AppNavigationBar(
      selectedIndex: _selectedIndex,
      onDestinationSelected: _select,
    );
    final pages = Row(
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
                        ? Categories(
                            controller: _controllers[i],
                            leadingContent: const ContinueReadingSection(),
                            bottomClearance: bottomClearance,
                            scrollRequest: _nativeScrollRequests[i],
                            isActive: _selectedIndex == i,
                          )
                        : Mine(
                            controller: _controllers[i],
                            scrollRequest: _nativeScrollRequests[i],
                            bottomClearance: bottomClearance,
                            isActive: _selectedIndex == i,
                          ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          pages,
          if (overlaysContent)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: bottomClearance,
              child: navigation,
            ),
        ],
      ),
      bottomNavigationBar: compact && !overlaysContent ? navigation : null,
    );
  }
}
