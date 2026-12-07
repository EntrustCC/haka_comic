import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/widgets/ios/ios_list_tile.dart';

/// 设置项行。保留原有的两个命名构造（withValue / withAction），
/// 内部改用 iOS 风格的 [IosListTile] 渲染。
class MenuListTile<T> extends StatelessWidget {
  const MenuListTile.withValue({
    super.key,
    this.icon,
    required this.title,
    required this.value,
    required this.items,
    this.onSelected,
    this.subtitle,
  }) : onTap = null;

  const MenuListTile.withAction({
    super.key,
    this.icon,
    required this.title,
    required this.onTap,
    this.value,
    this.subtitle,
  }) : items = null,
       onSelected = null;

  final String title;
  final String? value;
  final IconData? icon;
  final List<PopupMenuEntry<T>>? items;
  final ValueChanged<T>? onSelected;
  final VoidCallback? onTap;
  final Widget? subtitle;

  @override
  Widget build(BuildContext context) {
    return IosListTile(
      title: title,
      leading: icon,
      value: value,
      subtitle: _subtitleText(context),
      onTap: onTap ?? () => _showMenu(context),
    );
  }

  /// 原接口的 subtitle 是 Widget，iOS 行只需要纯文本。
  /// 这里尽力取文本，取不到就退化成 null，避免破坏现有调用。
  String? _subtitleText(BuildContext context) {
    final s = subtitle;
    if (s == null) return null;
    if (s is Text) {
      final data = s.data;
      if (data != null) return data;
      final span = s.textSpan;
      if (span is TextSpan) return span.toPlainText();
    }
    return null;
  }

  void _showMenu(BuildContext context) async {
    final RenderBox button = context.findRenderObject() as RenderBox;
    final RenderBox overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;
    final RelativeRect position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(Offset.zero, ancestor: overlay),
        button.localToGlobal(
          button.size.bottomRight(Offset.zero),
          ancestor: overlay,
        ),
      ),
      Offset.zero & overlay.size,
    );

    final value = await showMenu(
      context: context,
      position: position,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.sectionRadius + 2),
      ),
      items: items!,
    );

    if (value != null) {
      onSelected?.call(value);
    }
  }
}
