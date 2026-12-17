import 'dart:async';

import 'package:cc_comic/router/route_observer.dart';
import 'package:cc_comic/widgets/toast.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// A route-scoped bridge. Reading and persisted lock state remain in Flutter.
class ReaderMenuFeedback extends StatefulWidget {
  const ReaderMenuFeedback({super.key, required this.locked});

  final bool locked;

  @override
  State<ReaderMenuFeedback> createState() => _ReaderMenuFeedbackState();
}

class _ReaderMenuFeedbackState extends State<ReaderMenuFeedback>
    with RouteAware {
  static const _channel = MethodChannel('cc_comic/ios_ui');
  static int _nextOwner = 0;
  final int _owner = _nextOwner++;
  ModalRoute<void>? _route;
  int _generation = 0;
  bool _requested = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of<void>(context);
    if (route == _route) return;
    routeObserver.unsubscribe(this);
    _route = route;
    if (route != null) routeObserver.subscribe(this, route);
  }

  @override
  void didUpdateWidget(covariant ReaderMenuFeedback oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.locked == oldWidget.locked || _route?.isCurrent == false) return;
    _requested = true;
    unawaited(_show(widget.locked, ++_generation));
  }

  Future<void> _show(bool locked, int generation) async {
    try {
      if (await _channel.invokeMethod<bool>('showReaderMenuFeedback', {
            'owner': _owner,
            'locked': locked,
          }) ==
          true) {
        return;
      }
    } on MissingPluginException {
      // An older native runner can still use the existing fallback.
    } on PlatformException {
      // The native window can become unavailable during a transition.
    }
    if (!mounted || generation != _generation || _route?.isCurrent == false) {
      return;
    }
    Toast.show(message: locked ? '菜单已锁定' : '菜单已解锁');
  }

  void _hide() {
    ++_generation;
    if (!_requested) return;
    _requested = false;
    unawaited(_hideNative());
  }

  Future<void> _hideNative() async {
    try {
      await _channel.invokeMethod<void>('hideReaderMenuFeedback', _owner);
    } on MissingPluginException {
      // The native runner may not implement reader feedback yet.
    } on PlatformException {
      // A detached runner no longer has a visible badge.
    }
  }

  @override
  void didPushNext() => _hide();

  @override
  void didPop() => _hide();

  @override
  void dispose() {
    _hide();
    routeObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
