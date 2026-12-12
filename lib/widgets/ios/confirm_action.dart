import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoAlertDialog, CupertinoDialogAction, showCupertinoDialog;
import 'package:material_ui/material_ui.dart';

Future<bool?> confirmAction(
  BuildContext context, {
  required String title,
  required String action,
}) => showCupertinoDialog<bool>(
  context: context,
  builder: (dialog) => CupertinoAlertDialog(
    title: Text(title),
    actions: [
      CupertinoDialogAction(
        isDefaultAction: true,
        onPressed: () => Navigator.pop(dialog, false),
        child: const Text('取消'),
      ),
      CupertinoDialogAction(
        isDestructiveAction: true,
        onPressed: () => Navigator.pop(dialog, true),
        child: Text(action),
      ),
    ],
  ),
);
