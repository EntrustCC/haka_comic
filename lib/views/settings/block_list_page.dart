import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart' show Tooltip;
import 'package:haka_comic/widgets/empty.dart';
import 'package:haka_comic/widgets/toast.dart';

typedef BlockItemAction = FutureOr<void> Function(String value);

class BlockListPage extends StatelessWidget {
  const BlockListPage({
    super.key,
    required this.items,
    required this.addDialogTitle,
    required this.inputHintText,
    required this.lengthErrorMessage,
    required this.onInsert,
    required this.onDelete,
    this.minLength = 2,
    this.maxLength = 20,
    this.duplicateMessageBuilder,
  });

  final List<String> items;
  final String addDialogTitle;
  final String inputHintText;
  final String lengthErrorMessage;
  final BlockItemAction onInsert;
  final BlockItemAction onDelete;
  final int minLength;
  final int maxLength;
  final String Function(String value)? duplicateMessageBuilder;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: CupertinoColors.systemGroupedBackground.resolveFrom(context),
      child: Column(
        children: [
          Expanded(
            child: items.isEmpty
                ? const Empty()
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    itemCount: items.length,
                    separatorBuilder: (context, index) => Padding(
                      padding: const EdgeInsets.only(left: 30),
                      child: Container(
                        height: 1 / MediaQuery.devicePixelRatioOf(context),
                        color: CupertinoColors.separator.resolveFrom(context),
                      ),
                    ),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final isFirst = index == 0;
                      final isLast = index == items.length - 1;
                      final radius = const Radius.circular(10);
                      return ClipRRect(
                        key: ValueKey(item),
                        borderRadius: BorderRadius.only(
                          topLeft: isFirst ? radius : Radius.zero,
                          topRight: isFirst ? radius : Radius.zero,
                          bottomLeft: isLast ? radius : Radius.zero,
                          bottomRight: isLast ? radius : Radius.zero,
                        ),
                        child: ColoredBox(
                          color: CupertinoColors
                              .secondarySystemGroupedBackground
                              .resolveFrom(context),
                          child: CupertinoListTile(
                            title: Text(item),
                            trailing: CupertinoButton(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(44, 44),
                              onPressed: () async => onDelete(item),
                              child: const Tooltip(
                                message: '删除',
                                child: Icon(
                                  CupertinoIcons.delete,
                                  size: 20,
                                  color: CupertinoColors.systemRed,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: CupertinoButton.tinted(
                minimumSize: const Size.fromHeight(44),
                onPressed: () => _promptAndInsert(context),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(CupertinoIcons.add, size: 18),
                    const SizedBox(width: 6),
                    Text(addDialogTitle),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _promptAndInsert(BuildContext context) async {
    final input = await _showInputDialog(context);
    if (input == null) return;

    final value = input.trim();
    if (value.length < minLength || value.length > maxLength) {
      Toast.show(message: lengthErrorMessage);
      return;
    }

    if (items.contains(value)) {
      Toast.show(
        message: duplicateMessageBuilder?.call(value) ?? '「$value」已存在',
      );
      return;
    }

    await onInsert(value);
  }

  Future<String?> _showInputDialog(BuildContext context) async {
    String input = '';
    return showCupertinoDialog<String>(
      context: context,
      builder: (context) {
        return CupertinoAlertDialog(
          title: Text(addDialogTitle),
          content: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: CupertinoTextField(
              autofocus: true,
              placeholder: inputHintText,
              decoration: BoxDecoration(
                color: CupertinoColors.tertiarySystemFill.resolveFrom(context),
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.all(10),
              onChanged: (value) => input = value,
              onSubmitted: (value) => Navigator.of(context).pop(value),
            ),
          ),
          actions: [
            CupertinoDialogAction(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('取消'),
            ),
            CupertinoDialogAction(
              onPressed: () {
                Navigator.of(context).pop(input);
              },
              child: const Text('添加'),
            ),
          ],
        );
      },
    );
  }
}
