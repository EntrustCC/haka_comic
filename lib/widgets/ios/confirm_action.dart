import 'package:flutter/widgets.dart';
import 'package:cc_comic/widgets/ios/ios_dialogs.dart';

Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String action,
}) => IosDialogs.confirm(
  context,
  title: title,
  confirmLabel: action,
  destructive: true,
);
