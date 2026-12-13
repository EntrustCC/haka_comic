import 'dart:io';

import 'package:haka_comic/widgets/ios/ios_glass_button.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/database/read_record_helper.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/views/comic_details/read_status_bar.dart';
import 'package:haka_comic/views/comic_details/types.dart';

class ComicReadButtons extends StatelessWidget {
  const ComicReadButtons({
    super.key,
    required this.readRecord,
    required this.onStartRead,
  });

  final ComicReadRecord? readRecord;
  final ReadCallback onStartRead;

  @override
  Widget build(BuildContext context) {
    final record = readRecord;
    final colors = Theme.of(context).colorScheme;
    final compact = MediaQuery.sizeOf(context).height < 430;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(
          top: BorderSide(
            width: AppTheme.hairline,
            color: colors.outlineVariant,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (record != null && !compact) ...[
                  ReadStatusBar(readRecord: record),
                  const SizedBox(height: 8),
                ],
                LayoutBuilder(
                  builder: (context, box) {
                    final narrow =
                        box.maxWidth <
                        MediaQuery.textScalerOf(context).scale(17) * 9 + 114;
                    void resume() => onStartRead(
                      chapterId: record?.chapterId,
                      pageNo: record?.pageNo,
                    );
                    final primary = Platform.isIOS
                        ? IosGlassButton(
                            label: record == null ? '开始阅读' : '继续阅读',
                            systemImage: narrow ? null : 'book.fill',
                            prominent: true,
                            minimumHeight: 48,
                            fontSize: 17,
                            onPressed: resume,
                          )
                        : FilledButton(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: resume,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (!narrow) ...[
                                  const Icon(
                                    CupertinoIcons.book_fill,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                Flexible(
                                  child: Text(record == null ? '开始阅读' : '继续阅读'),
                                ),
                              ],
                            ),
                          );
                    if (record == null) return primary;
                    final restart = TextButton(
                      onPressed: () => onStartRead(),
                      child: const Text('从头开始'),
                    );
                    if (narrow && !compact) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [primary, restart],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: primary),
                        const SizedBox(width: 10),
                        if (narrow)
                          IconButton(
                            tooltip: '从头开始',
                            onPressed: () => onStartRead(),
                            icon: const Icon(CupertinoIcons.backward_end),
                          )
                        else
                          restart,
                      ],
                    );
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
