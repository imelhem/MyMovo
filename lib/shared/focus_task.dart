// Port of legacy-rn/src/hooks/useFocusTask.ts: reload a screen's data each
// time its route becomes current again, drop results from stale reads, and
// fail after 30 s.
import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const screenLoadTimeout = Duration(seconds: 30);

/// The path of the route on top. `push` leaves the configuration's `uri` at
/// the route underneath, so a pushed route's own location is read instead.
String visibleRoutePath(GoRouterDelegate delegate) {
  final config = delegate.currentConfiguration;
  final top = config.lastOrNull;
  return top is ImperativeRouteMatch ? top.matches.uri.path : config.uri.path;
}

mixin FocusTask<T extends StatefulWidget> on State<T> {
  /// The route path this screen lives at; focus means it is the location.
  String get focusPath;

  /// Loads the screen. Apply results only while [isCurrent] returns true.
  Future<void> load(bool Function() isCurrent);

  bool loading = true;
  bool failed = false;
  var _generation = 0;
  var _focused = false;
  GoRouterDelegate? _delegate;
  var _attached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final delegate = GoRouter.maybeOf(context)?.routerDelegate;
    if (!_attached || delegate != _delegate) {
      _attached = true;
      _delegate?.removeListener(_onRoute);
      _delegate = delegate?..addListener(_onRoute);
      _onRoute();
    }
  }

  @override
  void dispose() {
    _delegate?.removeListener(_onRoute);
    _generation++;
    super.dispose();
  }

  void _onRoute() {
    final delegate = _delegate;
    // Without a router (widget tests) the screen counts as focused.
    final focused = delegate == null || visibleRoutePath(delegate) == focusPath;
    if (focused == _focused) return;
    _focused = focused;
    if (focused) {
      unawaited(refresh());
    } else {
      _generation++;
    }
  }

  /// Legacy `refresh`: shows the loading state, then loads again.
  Future<void> refresh() async {
    if (!_focused || !mounted) return;
    final request = ++_generation;
    var finished = false;
    bool current() =>
        !finished && mounted && _focused && _generation == request;
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      await load(current).timeout(screenLoadTimeout);
      if (current()) setState(() => loading = false);
    } catch (error, stack) {
      if (current()) {
        debugPrint('Screen data load failed: $error\n$stack');
        setState(() {
          loading = false;
          failed = true;
        });
      }
    } finally {
      finished = true;
    }
  }

  void retry() => unawaited(refresh());
}
