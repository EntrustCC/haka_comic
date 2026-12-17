import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:cc_comic/database/read_record_helper.dart';
import 'package:cc_comic/theme/app_theme.dart';
import 'package:cc_comic/utils/extension.dart';
import 'package:material_ui/material_ui.dart';

class ReadStatusBar extends StatelessWidget {
  const ReadStatusBar({super.key, required this.readRecord});

  final ComicReadRecord readRecord;

  @override
  Widget build(BuildContext context) {
    final chapter = readRecord.chapterTitle;
    final page = '第 ${readRecord.pageNo + 1} 页';
    final colors = context.colorScheme;
    return Semantics(
      label: '上次读到：$chapter，$page',
      excludeSemantics: true,
      child: Row(
        spacing: 8,
        children: [
          Icon(CupertinoIcons.bookmark_fill, color: colors.primary, size: 15),
          Expanded(
            child: Text(
              chapter,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.subhead.copyWith(color: colors.onSurface),
            ),
          ),
          Text(
            page,
            style: AppTheme.subhead.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
