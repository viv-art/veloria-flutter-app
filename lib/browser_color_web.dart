import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

void setBrowserColor(Color color) {
  final hex =
      '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';

  web.document
      .querySelector('meta[name="theme-color"]')
      ?.setAttribute('content', hex);

  final html = web.document.documentElement as web.HTMLElement?;
  html?.style.backgroundColor = hex;

  web.document.body?.style.backgroundColor = hex;
}
