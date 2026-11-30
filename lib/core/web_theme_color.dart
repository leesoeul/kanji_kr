import 'web_theme_color_stub.dart'
    if (dart.library.js_interop) 'web_theme_color_web.dart' as impl;

/// 웹 상태바 theme-color와 html 배경을 페이지 배경색으로 맞춘다.
void updateWebThemeColor(String hex) {
  impl.updateWebThemeColor(hex);
}
