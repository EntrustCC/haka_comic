import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/utils/common.dart';
import 'package:haka_comic/widgets/ui_image.dart';

class ComicHeaderInfo extends StatelessWidget {
  const ComicHeaderInfo({super.key, required this.data});

  final Comic data;

  @override
  Widget build(BuildContext context) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            UiImage(
              borderRadius: BorderRadius.circular(8),
              shape: BoxShape.rectangle,
              url: data.thumb.url,
              cacheKey: data.thumb.cacheKey,
              height: 156,
              width: 106,
              cacheWidth: 212,
              filterQuality: FilterQuality.medium,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data.title,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: CupertinoColors.label.resolveFrom(context),
                      fontSize: 21,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (data.author?.isNotEmpty == true)
                    _CreditLink(
                      label: data.author!,
                      parameter: 'a',
                      icon: CupertinoIcons.person,
                    ),
                  if (data.chineseTeam.isNotEmpty)
                    _CreditLink(
                      label: data.chineseTeam,
                      parameter: 'ct',
                      icon: CupertinoIcons.person_2,
                    ),
                  const SizedBox(height: 4),
                  Text(
                    '${data.finished ? '已完结' : '连载中'} · ${_shortDate(data.updated_at)} 更新',
                    style: TextStyle(color: secondary, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        DecoratedBox(
          decoration: BoxDecoration(
            color: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(
              context,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            // 统计脱离封面旁的窄列，长数字与大字体也不会挤成竖列。
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Statistic(label: '喜欢', value: formatNumber(data.totalLikes)),
                _Statistic(label: '浏览', value: formatNumber(data.totalViews)),
                _Statistic(label: '页数', value: formatNumber(data.pagesCount)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _shortDate(String value) =>
      value.length >= 10 ? value.substring(0, 10) : value;
}

class _CreditLink extends StatelessWidget {
  const _CreditLink({
    required this.label,
    required this.parameter,
    required this.icon,
  });

  final String label;
  final String parameter;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: CupertinoButton(
          alignment: Alignment.centerLeft,
          padding: EdgeInsets.zero,
          minimumSize: const Size(44, 44),
          onPressed: () => context.push(
            Uri(
              path: '/comics',
              queryParameters: {parameter: label},
            ).toString(),
          ),
          child: Row(
            children: [
              Icon(icon, size: 15),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, height: 1.3),
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

class _Statistic extends StatelessWidget {
  const _Statistic({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      label: '$label $value',
      excludeSemantics: true,
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: CupertinoColors.label.resolveFrom(context),
              fontSize: 18,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: CupertinoColors.secondaryLabel.resolveFrom(context),
            ),
          ),
        ],
      ),
    ),
  );
}
