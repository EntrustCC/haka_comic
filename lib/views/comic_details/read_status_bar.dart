import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/database/read_record_helper.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/extension.dart';

class ReadStatusBar extends StatelessWidget {
  const ReadStatusBar({super.key, required this.readRecord});

  final ComicReadRecord? readRecord;

  @override
  Widget build(BuildContext context) {
    if (readRecord == null) return const SizedBox.shrink();

    final record = readRecord!;
    return Row(
      spacing: 6,
      children: [
        Icon(Icons.bookmark, color: context.colorScheme.primary, size: 16),
        Expanded(
          child: Text(
            '第 ${record.pageNo + 1} 页 · ${record.chapterTitle}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.subhead.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
