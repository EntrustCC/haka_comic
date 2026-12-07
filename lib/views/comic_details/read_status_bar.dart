import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/database/read_record_helper.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/extension.dart';

class ReadStatusBar extends StatelessWidget {
  const ReadStatusBar({
    super.key,
    required this.readRecord,
  });

  final ComicReadRecord? readRecord;

  @override
  Widget build(BuildContext context) {
    if (readRecord == null) return const SizedBox.shrink();

    final isDark = Theme.brightnessOf(context) == Brightness.dark;
    final tint = context.colorScheme.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.coverRadius + 2),
        color: isDark ? AppTheme.darkFill : AppTheme.fill,
      ),
      child: Row(
        spacing: 8,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bookmark, color: tint, size: 15),
          Expanded(
            child: Text(
              '上次阅读到${readRecord!.chapterTitle} P${readRecord!.pageNo + 1}',
              style: AppTheme.caption.copyWith(color: tint, fontSize: 13),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
