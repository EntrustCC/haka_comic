import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/database/read_record_helper.dart';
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
    final theme = CupertinoTheme.of(context);
    return Row(
      spacing: 10,
      children: [
        if (readRecord != null)
          Expanded(
            child: CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              color: CupertinoColors.secondarySystemFill.resolveFrom(context),
              onPressed: () => onStartRead(),
              child: Text(
                '从头开始',
                style: AppTheme.subhead.copyWith(color: theme.primaryColor),
              ),
            ),
          ),
        Expanded(
          child: CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            color: theme.primaryColor,
            onPressed: readRecord == null
                ? () => onStartRead()
                : () => onStartRead(
                    chapterId: readRecord!.chapterId,
                    pageNo: readRecord!.pageNo,
                  ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 7,
              children: [
                Icon(
                  readRecord == null
                      ? CupertinoIcons.book
                      : CupertinoIcons.play_fill,
                  size: 17,
                  color: theme.primaryContrastingColor,
                ),
                Flexible(
                  child: Text(
                    readRecord == null ? '开始阅读' : '继续阅读',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body.copyWith(
                      color: theme.primaryContrastingColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
