import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:haka_comic/config/app_config.dart';
import 'package:haka_comic/utils/extension.dart';
import 'package:haka_comic/utils/request/request.dart';
import 'package:haka_comic/views/reader/providers/list_state_provider.dart';
import 'package:haka_comic/views/reader/widgets/app_bar.dart';
import 'package:haka_comic/views/reader/widgets/bottom.dart';
import 'package:haka_comic/views/reader/widgets/menu_lock.dart';
import 'package:haka_comic/views/reader/widgets/next_chapter.dart';
import 'package:haka_comic/views/reader/widgets/page_no_tag.dart';
import 'package:haka_comic/views/reader/providers/reader_provider.dart';
import 'package:haka_comic/views/reader/widgets/reader_keyboard_listener.dart';
import 'package:haka_comic/views/reader/widgets/horizontal_list/horizontal_list.dart';
import 'package:haka_comic/views/reader/widgets/vertical_list/vertical_list.dart';
import 'package:haka_comic/widgets/error_page.dart';

class Reader extends StatefulWidget {
  const Reader({super.key});

  @override
  State<Reader> createState() => _ReaderState();
}

class _ReaderState extends State<Reader> {
  double _scrollAccumulator = 0;
  static const double _hideToolbarScrollThreshold = 30;
  @override
  void initState() {
    super.initState();

    context.reader.initPreloadController(context);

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
  void dispose() {
    // 恢复系统UI模式
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final readMode = context.selector((state) => state.readMode);

    final state = context.selector((state) => state.handler.state);

    final showPageNumbers = context.stateSelector((p) => p.showPageNumbers);
    final dimPagesInDarkMode = context.stateSelector(
      (p) => p.dimPagesInDarkMode,
    );

    final prev = context.reader.prev;
    final next = context.reader.next;

    // 阅读内容累计滚动后再收起菜单，避免轻微滑动误触，也保留锁定状态。
    final listWidget = NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification is ScrollUpdateNotification) {
          _scrollAccumulator += (notification.scrollDelta ?? 0).abs();
          if (_scrollAccumulator >= _hideToolbarScrollThreshold) {
            if (context.stateReader.lockMenu) {
              context.reader.collapseMenuLock();
            } else {
              context.reader.hideToolbar();
            }
            _scrollAccumulator = 0;
          }
        } else if (notification is ScrollEndNotification) {
          _scrollAccumulator = 0;
        }
        return false;
      },
      child: readMode.isVertical
          ? const VerticalList()
          : const HorizontalList(),
    );

    return Scaffold(
      backgroundColor: context.colorScheme.surfaceContainerLowest,
      body: Stack(
        children: [
          Positioned.fill(
            child: switch (state) {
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
                child: listWidget,
              ),
              Error(:final error) => ErrorPage(
                errorMessage: error.toString(),
                onRetry: context.reader.handler.refresh,
                canPop: true,
              ),
              _ => const Center(child: CupertinoActivityIndicator()),
            },
          ),

          if (showPageNumbers) const ReaderPageNoTag(),

          if (state is Success &&
              dimPagesInDarkMode &&
              context.brightness == Brightness.dark)
            const Positioned.fill(
              child: IgnorePointer(child: ColoredBox(color: Color(0x66000000))),
            ),

          const ReaderNextChapter(),

          const MenuLock(),

          const ReaderAppBar(),

          const ReaderBottom(),
        ],
      ),
    );
  }
}
