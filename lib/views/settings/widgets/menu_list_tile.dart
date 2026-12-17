import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoActionSheet,
        CupertinoActionSheetAction,
        CupertinoIcons,
        showCupertinoModalPopup;
import 'package:material_ui/material_ui.dart';
import 'package:cc_comic/widgets/ios/ios_list_tile.dart';
import 'package:cc_comic/widgets/ios/ios_menu_button.dart';

/// The stored value and the localized title are independent.
class MenuListTile<T> extends StatelessWidget {
  const MenuListTile.withValue({
    super.key,
    required this.icon,
    required this.title,
    required T this.current,
    required Map<T, String> this.options,
    required ValueChanged<T> this.onSelected,
    this.optionIcon,
    this.optionSymbol,
  }) : onTap = null,
       value = null,
       subtitle = null;

  const MenuListTile.withAction({
    super.key,
    this.icon,
    required this.title,
    required this.onTap,
    this.value,
    this.subtitle,
  }) : current = null,
       options = null,
       onSelected = null,
       optionIcon = null,
       optionSymbol = null;

  final String title;
  final String? value;
  final IconData? icon;
  final T? current;
  final Map<T, String>? options;
  final ValueChanged<T>? onSelected;
  final Widget Function(T)? optionIcon;
  final String Function(T)? optionSymbol;
  final VoidCallback? onTap;
  final Text? subtitle;

  @override
  Widget build(BuildContext context) {
    final options = this.options;
    final tile = IosListTile(
      title: title,
      leading: icon,
      value: options == null ? value : options[current],
      subtitle: subtitle?.data ?? subtitle?.textSpan?.toPlainText(),
      showChevron: onTap != null || (options != null && !Platform.isIOS),
      isChoice: options != null,
      onTap: options == null ? onTap : () => _choose(context, options),
    );
    if (options == null || options.isEmpty) return tile;
    final entries = options.entries.toList(growable: false);
    return IosMenuButton(
      settingsRow: tile,
      tooltip: title,
      semanticValue: options[current],
      systemImage: 'chevron.up.chevron.down',
      items: [
        for (var i = 0; i < entries.length; i++)
          IosMenuItem(
            id: '$i',
            title: entries[i].value,
            systemImage: optionSymbol?.call(entries[i].key),
            selected: entries[i].key == current,
          ),
      ],
      onSelected: (id) {
        final index = int.tryParse(id);
        if (!context.mounted ||
            index == null ||
            index < 0 ||
            index >= entries.length) {
          return;
        }
        final selected = entries[index].key;
        if (selected != current) onSelected!(selected);
      },
    );
  }

  Future<void> _choose(BuildContext context, Map<T, String> options) async {
    final selected = await showCupertinoModalPopup<T>(
      context: context,
      builder: (sheet) => CupertinoActionSheet(
        title: Text(title),
        actions: [
          for (final entry in options.entries)
            CupertinoActionSheetAction(
              isDefaultAction: entry.key == current,
              onPressed: () => Navigator.pop(sheet, entry.key),
              child: Semantics(
                selected: entry.key == current,
                child: Row(
                  children: [
                    if (optionIcon != null) ...[
                      optionIcon!(entry.key),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Text(entry.value, textAlign: TextAlign.start),
                    ),
                    const SizedBox(width: 8),
                    if (entry.key == current)
                      const Icon(CupertinoIcons.check_mark, size: 20),
                  ],
                ),
              ),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(sheet),
          child: const Text('取消'),
        ),
      ),
    );
    if (context.mounted && selected != null && selected != current) {
      onSelected!(selected);
    }
  }
}
