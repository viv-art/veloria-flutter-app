import 'package:flutter/material.dart';
import 'browser_color.dart';

class BrowserColorObserver extends NavigatorObserver {
  void _sync() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = navigator?.context;
      if (ctx != null) {
        setBrowserColor(Theme.of(ctx).scaffoldBackgroundColor);
      }
    });
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => _sync();

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _sync();

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _sync();
}
