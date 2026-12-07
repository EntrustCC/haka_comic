import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/common.dart';
import 'package:haka_comic/utils/extension.dart';
import 'package:haka_comic/utils/ui.dart';
import 'package:haka_comic/views/reader/providers/list_state_provider.dart';
import 'package:haka_comic/views/reader/providers/reader_provider.dart';
import 'package:haka_comic/views/reader/state/read_mode.dart';
import 'package:haka_comic/views/reader/widgets/reader_settings.dart';
import 'package:haka_comic/widgets/deferred_blur.dart';
import 'package:provider/provider.dart';

/// 顶部工具栏
///
/// 用 `CupertinoNavigationBar` 而不是 Material `AppBar`：
/// iOS 阅读器的工具栏是纯毛玻璃 + 居中标题，没有 elevation、没有 surfaceTint。
class ReaderAppBar extends StatelessWidget {
  const ReaderAppBar({super.key});

  static const double _barHeight = 44;

  void _openSettings(BuildContext cx) {
    showDialog(
      useSafeArea: false,
      context: cx,
      builder: (context) => MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: cx.reader),
          ChangeNotifierProvider.value(value: cx.stateReader),
        ],
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Dialog(
              insetPadding: UiMode.m1(context)
                  ? .zero
                  : const .symmetric(horizontal: 40, vertical: 24),
              child: SizedBox(
                width: UiMode.m1(context) ? constraints.maxWidth : 400,
                height: UiMode.m1(context) ? constraints.maxHeight : null,
                child: const ReaderSettings(),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final showToolbar = context.selector((p) => p.showToolbar);

    final readMode = context.selector((p) => p.readMode);

    final title = context.selector((p) => p.title);

    final isSmoothScroll = context.selector((p) => p.isSmoothScroll);

    final isDark = Theme.brightnessOf(context) == Brightness.dark;
    final tint = context.colorScheme.primary;

    final top = context.top;
    return AnimatedPositioned(
      duration: const Duration(milliseconds: 250),
      top: showToolbar ? 0 : -(_barHeight + top),
      left: 0,
      right: 0,
      height: _barHeight + top,
      child: RepaintBoundary(
        child: DeferredBlur(
          active: showToolbar,
          child: Container(
            padding: EdgeInsets.only(top: top),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: isDark ? AppTheme.darkSeparator : AppTheme.separator,
                  width: AppTheme.hairline,
                ),
              ),
            ),
            child: SizedBox(
              height: _barHeight,
              child: Row(
                children: [
                  // iOS 返回按钮：只有箭头，没有文字，左内边距 8。
                  GestureDetector(
                    onTap: () => context.pop(),
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(
                        Icons.arrow_back_ios_new,
                        size: 18,
                        color: tint,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.title.copyWith(
                        fontSize: 16,
                        color: isDark ? AppTheme.darkLabel : AppTheme.label,
                      ),
                    ),
                  ),
                  if (isSmoothScroll)
                    const SizedBox(width: 34)
                  else ...[
                    GestureDetector(
                      onTap: () => _openSettings(context),
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Icon(Icons.tune, size: 20, color: tint),
                      ),
                    ),
                    MenuAnchor(
                      menuChildren: ReadMode.values.map((mode) {
                        return MenuItemButton(
                          onPressed: () {
                            context.reader.readMode = mode;
                            context.reader.openOrCloseToolbar();
                          },
                          child: Row(
                            spacing: 6,
                            children: [
                              Text(mode.displayName, style: AppTheme.rowTitle),
                              if (mode == readMode)
                                Icon(Icons.done, size: 16, color: tint),
                            ],
                          ),
                        );
                      }).toList(),
                      builder: (context, controller, child) {
                        return GestureDetector(
                          onTap: () {
                            if (controller.isOpen) {
                              controller.close();
                            } else {
                              controller.open();
                            }
                          },
                          behavior: HitTestBehavior.opaque,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Icon(
                              Icons.chrome_reader_mode_outlined,
                              size: 20,
                              color: tint,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
