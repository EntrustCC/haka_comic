import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/widgets/ios/ios_list_tile.dart';

/// 设置项行。保留现有构造和 PopupMenuEntry 选择接口。
class MenuListTile<T> extends StatelessWidget {
  const MenuListTile.withValue({
    super.key,
    this.icon,
    required this.title,
    required this.value,
    required this.items,
    this.onSelected,
    this.subtitle,
    this.destructive = false,
  }) : onTap = null;

  const MenuListTile.withAction({
    super.key,
    this.icon,
    required this.title,
    required this.onTap,
    this.value,
    this.subtitle,
    this.destructive = false,
  }) : items = null,
       onSelected = null;

  final String title;
  final String? value;
  final IconData? icon;
  final List<PopupMenuEntry<T>>? items;
  final ValueChanged<T>? onSelected;
  final VoidCallback? onTap;
  final Widget? subtitle;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    return IosListTile(
      title: title,
      leading: icon,
      value: value,
      subtitle: _subtitleText(),
      destructive: destructive,
      onTap: onTap ?? () => _showMenu(context),
    );
  }

  /// 旧接口接受 Widget 副标题；设置页摘要只呈现纯文本。
  String? _subtitleText() {
    final value = subtitle;
    if (value is Text) {
      if (value.data != null) return value.data;
      if (value.textSpan case final TextSpan span) return span.toPlainText();
    }
    return null;
  }

  Future<void> _showMenu(BuildContext context) async {
    final options = items!.whereType<PopupMenuItem<T>>().toList();
    final selected = await showCupertinoModalPopup<T>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: Text(title),
        actions: [
          for (final option in options)
            CupertinoActionSheetAction(
              isDefaultAction: _isSelected(option),
              onPressed: () {
                if (!option.enabled) return;
                option.onTap?.call();
                Navigator.of(context).pop(option.value);
              },
              child: Row(
                children: [
                  if (_leading(option.child) case final Widget leading) ...[
                    leading,
                    const SizedBox(width: 12),
                  ],
                  Expanded(child: _menuLabel(option.child)),
                  if (_isSelected(option))
                    Icon(
                      CupertinoIcons.checkmark,
                      size: 18,
                      color: CupertinoTheme.of(context).primaryColor,
                    ),
                ],
              ),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
      ),
    );

    if (selected != null) onSelected?.call(selected);
  }

  bool _isSelected(PopupMenuItem<T> item) {
    final child = item.child;
    if (child is ListTile) {
      if (child.selected) return true;
      if (child.leading case final Icon icon) {
        return icon.icon == Icons.check_circle ||
            icon.icon == Icons.check_circle_outline;
      }
    }
    if (child is Row) {
      return child.children.whereType<Icon>().any(
        (icon) => icon.icon == Icons.check_circle,
      );
    }
    return false;
  }

  Widget? _leading(Widget? child) => child is ListTile ? child.leading : null;

  Widget _menuLabel(Widget? child) {
    if (child is ListTile) return child.title ?? const SizedBox.shrink();
    return child ?? const SizedBox.shrink();
  }
}
