import 'dart:html' as html;

void setWebBackgroundColor(String color) {
  html.document.documentElement?.style.backgroundColor = color;
  html.document.body?.style.backgroundColor = color;

  final themeColor = html.document.querySelector(
    'meta[name="theme-color"]',
  );

  themeColor?.setAttribute('content', color);
}
