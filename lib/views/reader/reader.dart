import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/utils/common.dart' show isIOS;
import 'package:cc_comic/utils/extension.dart';
import 'package:cc_comic/utils/request/request.dart';
import 'package:cc_comic/views/reader/providers/list_state_provider.dart';
import 'package:cc_comic/views/reader/widgets/app_bar.dart';
import 'package:cc_comic/views/reader/widgets/bottom.dart';
import 'package:cc_comic/views/reader/widgets/menu_lock.dart';
import 'package:cc_comic/views/reader/widgets/next_chapter.dart';
import 'package:cc_comic/views/reader/widgets/page_no_tag.dart';
import 'package:cc_comic/views/reader/widgets/reader_menu_feedback.dart';
import 'package:cc_comic/views/reader/providers/reader_provider.dart';
import 'package:cc_comic/views/reader/widgets/reader_keyboard_listener.dart';
import 'package:cc_comic/views/reader/widgets/horizontal_list/horizontal_list.dart';
import 'package:cc_comic/views/reader/widgets/vertical_list/vertical_list.dart';
import 'package:cc_comic/widgets/error_page.dart';

class Reader extends StatefulWidget {
  const Reader({super.key});

  @override
  State<Reader> createState() => _ReaderState();
}

class _ReaderState extends State<Reader> with WidgetsBindingObserver {
  late final ReaderProvider _reader;
  double _lockScrollDistance = 0;
  double _dragDistance = 0;

  bool _onReaderScroll(ScrollNotification notification) {
    if (notification is ScrollEndNotification ||
        notification is ScrollStartNotification) {
      _dragDistance = 0;
    }
    if (notification is ScrollUpdateNotification &&
        notification.dragDetails != null &&
        context.reader.showToolbar &&
        !context.reader.isPageTurning) {
      _dragDistance += (notification.scrollDelta ?? 0).abs();
      if (_dragDistance >= 16) context.reader.hideToolbar();
    }
    if (notification is ScrollEndNotification ||
        !context.stateReader.lockMenu ||
        !context.reader.menuLockExpanded) {
      _lockScrollDistance = 0;
    } else if (notification is ScrollUpdateNotification) {
      _lockScrollDistance += (notification.scrollDelta ?? 0).abs();
      if (_lockScrollDistance >= 30) {
        _lockScrollDistance = 0;
        context.reader.collapseMenuLock();
      }
    }
    return false;
  }

  @override
  void initState() {
    super.initState();

    _reader = context.reader;
    _reader.initPreloadController(context);
    final binding = WidgetsBinding.instance;
    binding.addObserver(this);
    final state = binding.lifecycleState;
    if (state != null) didChangeAppLifecycleState(state);

    // 设置沉浸式阅读模式
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersive);

    if (AppConf().enableVolume) {
      context.reader.volumeController.startListening(
        volumeUpAction: context.reader.volumeUpAction,
        volumeDownAction: context.reader.volumeDownAction,
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _reader.setAppActive(state == AppLifecycleState.resumed);
  }

  @override
  void didHaveMemoryPressure() {
    _reader.preloadController.clearPreloads();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // 恢复系统UI模式
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final readMode = context.selector((state) => state.readMode);

    final locked = context.stateSelector((state) => state.lockMenu);

    final state = context.selector((state) => state.handler.state);

    final showPageNumbers = context.stateSelector((p) => p.showPageNumbers);
    final dimPagesInDarkMode = context.stateSelector(
      (p) => p.dimPagesInDarkMode,
    );

    final prev = context.reader.prev;
    final next = context.reader.next;

    final hasPages = state is Success && context.reader.images.isNotEmpty;

    final listWidget = readMode.isVertical
        ? const VerticalList()
        : const HorizontalList();

    return Scaffold(
      backgroundColor: context.colorScheme.surfaceContainerLowest,
      body: Stack(
        // A hidden overlay can return SizedBox.shrink; chrome must not size the page.
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: switch (state) {
              Success() when !hasPages => ErrorPage(
                errorMessage: '本章暂无可读页面',
                onRetry: context.reader.handler.refresh,
                canPop: true,
              ),
              Success() => ReaderKeyboardListener(
                handlers: {
                  LogicalKeyboardKey.arrowLeft: prev,
                  LogicalKeyboardKey.arrowRight: next,
                  LogicalKeyboardKey.arrowUp: prev,
                  LogicalKeyboardKey.arrowDown: next,
                  LogicalKeyboardKey.pageUp: prev,
                  LogicalKeyboardKey.pageDown: next,
                  LogicalKeyboardKey.keyA: prev,
                  LogicalKeyboardKey.keyD: next,
                  LogicalKeyboardKey.audioVolumeUp: prev,
                  LogicalKeyboardKey.audioVolumeDown: next,
                },
                child: NotificationListener<ScrollNotification>(
                  onNotification: _onReaderScroll,
                  child: listWidget,
                ),
              ),
              Error(:final error) => ErrorPage(
                errorMessage: error.toString(),
                onRetry: context.reader.handler.refresh,
                canPop: true,
              ),
              _ => SafeArea(
                child: Stack(
                  children: [
                    const Center(child: CircularProgressIndicator()),
                    Align(
                      alignment: Alignment.topLeft,
                      child: BackButton(
                        onPressed: () => Navigator.maybePop(context),
                      ),
                    ),
                  ],
                ),
              ),
            },
          ),

          if (hasPages && showPageNumbers) const ReaderPageNoTag(),

          if (hasPages &&
              dimPagesInDarkMode &&
              context.brightness == Brightness.dark)
            const Positioned.fill(
              child: IgnorePointer(child: ColoredBox(color: Color(0x66000000))),
            ),

          if (hasPages) const ReaderNextChapter(),
          if (locked && hasPages) const MenuLock(),
          if (hasPages) const ReaderAppBar(),
          const ReaderBottom(),
          if (isIOS) ReaderMenuFeedback(locked: locked),
        ],
      ),
    );
  }
}
