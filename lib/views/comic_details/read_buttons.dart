import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:cc_comic/database/read_record_helper.dart';
import 'package:cc_comic/theme/app_theme.dart';
import 'package:cc_comic/views/comic_details/read_status_bar.dart';
import 'package:cc_comic/views/comic_details/types.dart';
import 'package:cc_comic/widgets/ios/ios_glass_button.dart';
import 'package:material_ui/material_ui.dart';

/// Only one primary reading action; restarting is a deliberate menu action.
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
    final label = record == null ? '开始阅读' : '继续阅读';

    void read() =>
        onStartRead(chapterId: record?.chapterId, pageNo: record?.pageNo);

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
                if (record != null) ...[
                  ReadStatusBar(readRecord: record),
                  const SizedBox(height: 8),
                ],
                LayoutBuilder(
                  builder: (context, box) {
                    final showIcon =
                        box.maxWidth >=
                        MediaQuery.textScalerOf(context).scale(17) * 7 + 48;
                    return Platform.isIOS
                        ? IosGlassButton(
                            label: label,
                            systemImage: showIcon ? 'book.fill' : null,
                            prominent: true,
                            minimumHeight: 48,
                            fontSize: 17,
                            onPressed: read,
                          )
                        : FilledButton(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              shape: const StadiumBorder(),
                            ),
                            onPressed: read,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              spacing: 8,
                              children: [
                                if (showIcon)
                                  const Icon(
                                    CupertinoIcons.book_fill,
                                    size: 20,
                                  ),
                                Flexible(
                                  child: Text(
                                    label,
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            ),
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
