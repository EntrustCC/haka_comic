import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/common.dart';
import 'package:haka_comic/utils/extension.dart';
import 'package:haka_comic/views/comic_details/icon_text.dart';
import 'package:haka_comic/widgets/toast.dart';
import 'package:haka_comic/widgets/ui_image.dart';

class ComicHeaderInfo extends StatelessWidget {
  const ComicHeaderInfo({super.key, required this.data, this.likes});

  final Comic data;
  final int? likes;

  @override
  Widget build(BuildContext context) {
    final isDark = context.brightness == Brightness.dark;
    final secondary = isDark
        ? AppTheme.darkSecondaryLabel
        : AppTheme.secondaryLabel;

    final cover = UiImage(
      borderRadius: BorderRadius.circular(AppTheme.coverRadius),
      shape: BoxShape.rectangle,
      url: data.thumb.url,
      cacheKey: data.thumb.cacheKey,
      height: 170,
      width: 115,
      cacheWidth: 115,
      filterQuality: FilterQuality.medium,
    );
    final metadata = Column(
      spacing: 6,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${data.finished ? "已完结" : "连载中"}  ·  ${data.epsCount} 章',
          style: AppTheme.sectionHeader.copyWith(
            color: context.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
        SelectionArea(
          child: Text(
            data.title,
            style: AppTheme.title.copyWith(
              color: isDark ? AppTheme.darkLabel : AppTheme.label,
              fontSize: 19,
              height: 1.3,
            ),
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (data.author?.isNotEmpty == true)
          _InfoRow(
            onTap: () => context.push(
              Uri(
                path: '/comics',
                queryParameters: {'a': data.author},
              ).toString(),
            ),
            data: data.author,
            icon: CupertinoIcons.person,
          ),
        if (data.chineseTeam.isNotEmpty == true)
          _InfoRow(
            onTap: () => context.push(
              Uri(
                path: '/comics',
                queryParameters: {'ct': data.chineseTeam},
              ).toString(),
            ),
            data: data.chineseTeam,
            icon: Icons.translate,
          ),
        Wrap(
          spacing: 10,
          runSpacing: 4,
          children: [
            IconText(
              icon: Icon(CupertinoIcons.heart, size: 15, color: secondary),
              text: formatNumber(likes ?? data.totalLikes, decimalDigits: 1),
            ),
            IconText(
              icon: Icon(CupertinoIcons.eye, size: 15, color: secondary),
              text: formatNumber(data.totalViews, decimalDigits: 1),
            ),
            IconText(
              icon: Icon(CupertinoIcons.photo, size: 15, color: secondary),
              text: formatNumber(data.pagesCount),
            ),
          ],
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth < 305 ||
            MediaQuery.textScalerOf(context).scale(17) > 24) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              Center(child: cover),
              metadata,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: [
            cover,
            Expanded(child: metadata),
          ],
        );
      },
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.data, required this.onTap, required this.icon});

  final String? data;
  final VoidCallback onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final name = data ?? '';
    final color = context.colorScheme.primary;
    return Row(
      children: [
        Expanded(
          child: Semantics(
            button: true,
            child: InkWell(
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Row(
                  children: [
                    Icon(icon, size: 16, color: color),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.subhead.copyWith(color: color),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        IconButton(
          constraints: const BoxConstraints.tightFor(width: 44, height: 44),
          tooltip: '复制$name',
          icon: Icon(CupertinoIcons.doc_on_doc, size: 17, color: color),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: name));
            Toast.show(message: '已复制');
          },
        ),
      ],
    );
  }
}
