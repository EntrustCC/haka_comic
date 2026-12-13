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
  Widget build(BuildContext context) => CupertinoListTile(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    leading: ExcludeSemantics(
      child: Icon(
        icon,
        size: 23,
        color: CupertinoColors.label.resolveFrom(context),
      ),
    ),
    leadingSize: 26,
    leadingToTitle: 14,
    title: Text(title, style: const TextStyle(fontSize: 17)),
    additionalInfo: accessory ?? (value == null ? null : Text(value!)),
    trailing: const CupertinoListTileChevron(),
    onTap: () => context.push(route),
  );
}
