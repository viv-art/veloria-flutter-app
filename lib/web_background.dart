import 'package:flutter/widgets.dart';
import 'browser_color.dart';

void setWebBackgroundColor(String color) {
  final hex = color.replaceAll('#', '');
  final value = int.parse(hex.length == 6 ? 'FF$hex' : hex, radix: 16);
  setBrowserColor(Color(value));
}
