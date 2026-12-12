import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/extension.dart';
import 'package:haka_comic/views/reader/providers/list_state_provider.dart';
import 'package:haka_comic/views/reader/providers/reader_provider.dart';
import 'package:haka_comic/widgets/deferred_blur.dart';

class ReaderAppBar extends StatelessWidget {
  const ReaderAppBar({super.key});

  @override
  Widget build(BuildContext context) {
    final visible = context.selector((p) => p.showToolbar);
    final title = context.selector((p) => p.title);
    final chapter = context.selector((p) => p.chapter.title);
    final automatic = context.selector((p) => p.isPageTurning);
    final locked = context.stateSelector((p) => p.lockMenu);
    final colors = context.colorScheme;
    final top = context.top;
    final font = MediaQuery.textScalerOf(context).scale(16);
    final height = (font * 2.6 + 12).clamp(52.0, 112.0);
    return AnimatedPositioned(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 230),
      curve: Curves.easeOutCubic,
      top: visible ? 0 : -(height + top),
      left: 0,
      right: 0,
      height: height + top,
      child: ExcludeSemantics(
        excluding: !visible,
        child: IgnorePointer(
          ignoring: !visible,
          child: DeferredBlur(
            active: visible,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                context.left + 4,
                top,
                context.right + 4,
                0,
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: '返回',
                    color: colors.primary,
                    icon: const Icon(CupertinoIcons.back, size: 23),
                    onPressed: () => Navigator.maybePop(context),
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.rowTitle.copyWith(
                                fontWeight: FontWeight.w600,
                                color: colors.onSurface,
                              ),
                            ),
                          ),
                          if (chapter.isNotEmpty && chapter != title)
                            Flexible(
                              child: Text(
                                chapter,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.subhead.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (automatic || locked)
                    const SizedBox(width: 48)
                  else
                    IconButton(
                      tooltip: '锁定菜单',
                      color: colors.primary,
                      icon: const Icon(CupertinoIcons.lock_open, size: 21),
                      onPressed: () {
                        context.stateReader.toggleLockMenu();
                        context.reader.hideToolbar();
                      },
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
