import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:go_router/go_router.dart';

/// 账户页使用中性线性图标，蓝色仅留给明确的操作。
class MineMenuRow extends StatelessWidget {
  const MineMenuRow({
    super.key,
    required this.title,
    required this.icon,
    required this.route,
    this.value,
    this.accessory,
  });

  final String title;
  final IconData icon;
  final String route;
  final String? value;
  final Widget? accessory;

  @override
  Widget build(BuildContext context) {
    final info = accessory ?? (value == null ? null : Text(value!));
    final stacked =
        MediaQuery.textScalerOf(context).scale(17) >= 22 ||
        (value?.length ?? 0) > 5;
    return CupertinoListTile(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      leading: ExcludeSemantics(
        child: Icon(
          icon,
          size: 22,
          color: CupertinoColors.label.resolveFrom(context),
        ),
      ),
      leadingSize: 24,
      leadingToTitle: 12,
      title: Text(
        title,
        maxLines: stacked ? 3 : 1,
        style: const TextStyle(fontSize: 17),
      ),
      subtitle: stacked ? info : null,
      additionalInfo: stacked ? null : info,
      trailing: const CupertinoListTileChevron(),
      onTap: () => context.push(route),
    );
  }
}
