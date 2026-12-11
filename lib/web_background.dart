import 'web_background_stub.dart'
    if (dart.library.html) 'web_background_web.dart' as platform;

void setWebBackgroundColor(String color) {
  platform.setWebBackgroundColor(color);
}
