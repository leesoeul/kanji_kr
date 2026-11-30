import 'dart:js_interop';

@JS('updateAppThemeColor')
external void _updateAppThemeColor(String hex);

void updateWebThemeColor(String hex) {
  _updateAppThemeColor(hex);
}
