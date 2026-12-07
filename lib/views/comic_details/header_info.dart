import 'package:flutter/gestures.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/common.dart';
import 'package:haka_comic/views/comic_details/icon_text.dart';
import 'package:haka_comic/widgets/toast.dart';
import 'package:haka_comic/widgets/ui_image.dart';

class ComicHeaderInfo extends StatelessWidget {
  const ComicHeaderInfo({super.key, required this.data});

  final Comic data;

  @override
  Widget build(BuildContext context) {
    final label = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 14,
      children: [
        UiImage(
          borderRadius: BorderRadius.circular(AppTheme.coverRadius),
          shape: BoxShape.rectangle,
          url: data.thumb.url,
          cacheKey: data.thumb.cacheKey,
          height: 156,
          width: 106,
          cacheWidth: 212,
          filterQuality: FilterQuality.medium,
        ),
        Expanded(
          child: Column(
            spacing: 8,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectionArea(
                child: Text(
                  data.title,
                  style: AppTheme.title.copyWith(
                    color: label,
                    fontSize: 21,
                    height: 1.25,
                  ),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (data.author?.isNotEmpty == true)
                _InfoRow(
                  onTap: () => context.push('/comics?a=${data.author}'),
                  data: data.author,
                  icon: CupertinoIcons.person,
                ),
              if (data.chineseTeam.isNotEmpty == true)
                _InfoRow(
                  onTap: () => context.push('/comics?ct=${data.chineseTeam}'),
                  data: data.chineseTeam,
                  icon: CupertinoIcons.person_2,
                ),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  IconText(
                    icon: Icon(
                      CupertinoIcons.heart,
                      size: 14,
                      color: secondary,
                    ),
                    text: formatNumber(data.totalLikes),
                  ),
                  IconText(
                    icon: Icon(CupertinoIcons.eye, size: 14, color: secondary),
                    text: formatNumber(data.totalViews),
                  ),
                  IconText(
                    icon: Icon(
                      CupertinoIcons.photo,
                      size: 14,
                      color: secondary,
                    ),
                    text: formatNumber(data.pagesCount),
                  ),
                ],
              ),
              Text(
                data.finished
                    ? '已完结'
                    : '连载中 · 更新于 ${_shortDate(data.updated_at)}',
                style: AppTheme.caption.copyWith(color: secondary),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _shortDate(String value) =>
      value.length >= 10 ? value.substring(0, 10) : value;
}

class _InfoRow extends StatefulWidget {
  const _InfoRow({required this.data, this.onTap, required this.icon});

  final String? data;
  final VoidCallback? onTap;
  final IconData icon;

  @override
  State<_InfoRow> createState() => _InfoRowState();
}

class _InfoRowState extends State<_InfoRow> {
  late final TapGestureRecognizer _tapRecognizer;

  @override
  void initState() {
    super.initState();
    _tapRecognizer = TapGestureRecognizer()..onTap = widget.onTap;
  }

  @override
  void didUpdateWidget(covariant _InfoRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    _tapRecognizer.onTap = widget.onTap;
  }

  @override
  void dispose() {
    _tapRecognizer.dispose();
    super.dispose();
  }

  Future<void> _copyData() async {
    await Clipboard.setData(ClipboardData(text: widget.data ?? ''));
    Toast.show(message: '已复制');
  }

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.only(right: 5),
              child: Icon(
                widget.icon,
                size: 14,
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
            ),
          ),
          TextSpan(text: widget.data ?? '', recognizer: _tapRecognizer),
          const WidgetSpan(child: SizedBox(width: 6)),
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _copyData,
              child: Icon(
                CupertinoIcons.doc_on_doc,
                size: 14,
                color: CupertinoColors.tertiaryLabel.resolveFrom(context),
              ),
            ),
          ),
        ],
      ),
      style: AppTheme.caption.copyWith(
        color: CupertinoColors.secondaryLabel.resolveFrom(context),
        fontSize: 13,
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
