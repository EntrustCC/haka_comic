import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/utils/common.dart';
import 'package:haka_comic/widgets/ui_image.dart';

class ComicCreator extends StatelessWidget {
  const ComicCreator({
    super.key,
    required this.creator,
    required this.updatedAt,
  });

  final Creator? creator;

  final String? updatedAt;

  @override
  Widget build(BuildContext context) {
    final String time = updatedAt == null ? '' : updatedAt!.split('T').first;
    return CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      borderRadius: BorderRadius.circular(16),
      color: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(
        context,
      ),
      onPressed: creator == null ? null : () => showCreator(context, creator),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
        child: Row(
          spacing: 10,
          children: [
            UiImage(
              shape: .circle,
              url: creator?.avatar?.url ?? '',
              cacheKey: creator?.avatar?.cacheKey,
              width: 40,
              height: 40,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 3,
                children: [
                  Text(
                    creator?.name ?? '上传者信息暂不可用',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: CupertinoColors.label.resolveFrom(context),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    time.isEmpty ? '上传者' : '上传者 · $time',
                    style: TextStyle(
                      fontSize: 13,
                      color: CupertinoColors.secondaryLabel.resolveFrom(
                        context,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              CupertinoIcons.chevron_right,
              size: 16,
              color: CupertinoColors.tertiaryLabel.resolveFrom(context),
            ),
          ],
        ),
      ),
    );
  }
}
