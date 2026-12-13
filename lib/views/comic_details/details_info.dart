import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/views/comic_details/creator.dart';
import 'package:haka_comic/views/comic_details/tag_group.dart';

/// 低频的分类、标签与上传者按需展开，不挤占阅读和选章入口。
class DetailsInfo extends StatefulWidget {
  const DetailsInfo({super.key, required this.comic});

  final Comic comic;

  @override
  State<DetailsInfo> createState() => _DetailsInfoState();
}

class _DetailsInfoState extends State<DetailsInfo> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final comic = widget.comic;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: const Size(44, 44),
          onPressed: () => setState(() => _expanded = !_expanded),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '作品信息',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: CupertinoColors.label.resolveFrom(context),
                  ),
                ),
              ),
              Text(
                _expanded ? '收起' : '展开',
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(width: 4),
              Icon(
                _expanded
                    ? CupertinoIcons.chevron_up
                    : CupertinoIcons.chevron_down,
                size: 13,
              ),
            ],
          ),
        ),
        if (!_expanded)
          Text(
            comic.categories.isEmpty
                ? '分类、标签与上传者'
                : comic.categories.join(' · '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              color: CupertinoColors.secondaryLabel.resolveFrom(context),
            ),
          )
        else ...[
          if (comic.categories.isNotEmpty) ...[
            const SizedBox(height: 8),
            ComicTagGroup(data: comic, type: '分类'),
          ],
          if (comic.tags.isNotEmpty) ...[
            const SizedBox(height: 12),
            ComicTagGroup(data: comic, type: '标签'),
          ],
          const SizedBox(height: 16),
          ComicCreator(creator: comic.creator, updatedAt: comic.updated_at),
        ],
      ],
    );
  }
}
