import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class ReduceTransparency extends InheritedWidget {
  const ReduceTransparency({
    super.key,
    required super.child,
    required this.enabled,
  });

  final bool enabled;

  static final changes = Platform.isIOS
      ? const EventChannel('haka_comic/reduce_transparency')
            .receiveBroadcastStream()
            .cast<bool>()
      : null;

  static bool of(BuildContext context) =>
      MediaQuery.highContrastOf(context) ||
      (context
              .dependOnInheritedWidgetOfExactType<ReduceTransparency>()
              ?.enabled ??
          false);

  @override
  bool updateShouldNotify(ReduceTransparency oldWidget) =>
      enabled != oldWidget.enabled;
}
