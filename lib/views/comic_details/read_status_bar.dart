import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:haka_comic/database/read_record_helper.dart';
import 'package:haka_comic/theme/app_theme.dart';

class ReadStatusBar extends StatelessWidget {
  const ReadStatusBar({super.key, required this.readRecord});

  final ComicReadRecord? readRecord;

  @override
  Widget build(BuildContext context) {
    if (readRecord == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
      child: Row(
        spacing: 8,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            CupertinoIcons.bookmark_fill,
            color: CupertinoColors.secondaryLabel.resolveFrom(context),
            size: 15,
          ),
          Expanded(
            child: Text(
              '上次阅读到${readRecord!.chapterTitle} P${readRecord!.pageNo + 1}',
              style: AppTheme.caption.copyWith(
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
                fontSize: 13,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
