import 'dart:js_interop';
import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

void setBrowserColor(Color color) {
  final hex =
      '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';

  var meta = web.document.querySelector('meta[name="theme-color"]');
  if (meta == null) {
    final created = web.document.createElement('meta') as web.HTMLMetaElement;
    created.name = 'theme-color';
    web.document.head?.append(created);
    meta = created;
  }
  meta.setAttribute('content', hex);

  final html = web.document.documentElement as web.HTMLElement?;
  html?.style.backgroundColor = hex;
  web.document.body?.style.backgroundColor = hex;

  web.console.log('browser color set to $hex'.toJS);
}
