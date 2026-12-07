import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/views/reader/providers/list_state_provider.dart';
import 'package:haka_comic/views/reader/providers/reader_provider.dart';
import 'package:haka_comic/views/reader/state/read_mode.dart';
import 'package:haka_comic/views/reader/widgets/reader_settings.dart';
import 'package:haka_comic/widgets/ios/ios_menu_button.dart';
import 'package:provider/provider.dart';

class ReaderAppBar extends StatelessWidget {
  const ReaderAppBar({super.key});

  void _openSettings(BuildContext context) {
    final reader = context.reader;
    final listState = context.stateReader;
    showCupertinoSheet<void>(
      context: context,
      showDragHandle: true,
      scrollableBuilder: (context, controller) => MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: reader),
          ChangeNotifierProvider.value(value: listState),
        ],
        child: ReaderSettings(scrollController: controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shown = context.selector((p) => p.showToolbar);
    final readMode = context.selector((p) => p.readMode);
    final title = context.selector((p) => p.title);
    final smooth = context.selector((p) => p.isSmoothScroll);
    final top = MediaQuery.paddingOf(context).top;

    return AnimatedPositioned(
      duration: const Duration(milliseconds: 250),
      top: shown ? 0 : -(44 + top),
      left: 0,
      right: 0,
      height: 44 + top,
      child: IgnorePointer(
        ignoring: !shown,
        child: ExcludeSemantics(
          excluding: !shown,
          child: CupertinoNavigationBar(
            transitionBetweenRoutes: false,
            automaticBackgroundVisibility: false,
            automaticallyImplyLeading: false,
            padding: const EdgeInsetsDirectional.only(start: 4, end: 4),
            backgroundColor: CupertinoColors.systemBackground
                .resolveFrom(context)
                .withValues(alpha: 0.9),
            leading: CupertinoNavigationBarBackButton(
              onPressed: () => context.pop(),
            ),
            middle: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: smooth
                ? null
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: () => _openSettings(context),
                        child: const SizedBox.square(
                          dimension: 44,
                          child: Icon(
                            CupertinoIcons.slider_horizontal_3,
                            size: 22,
                          ),
                        ),
                      ),
                      IosMenuButton(
                        tooltip: '阅读方式',
                        systemImage: 'book',
                        icon: CupertinoIcons.book,
                        items: ReadMode.values
                            .map(
                              (mode) => IosMenuItem(
                                id: mode.name,
                                title: mode.displayName,
                                selected: mode == readMode,
                              ),
                            )
                            .toList(),
                        onSelected: (id) {
                          context.reader.readMode = ReadMode.fromName(id);
                          context.reader.openOrCloseToolbar();
                        },
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
