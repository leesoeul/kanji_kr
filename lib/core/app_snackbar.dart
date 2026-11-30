import 'package:flutter/material.dart';

/// 안내 스낵바. 띄우기 전에 기존 스낵바를 지워서 연속 탭에 쌓이지 않게 한다.
void showAppSnackBar(
  BuildContext context, {
  required String message,
  Duration duration = const Duration(seconds: 2),
  SnackBarAction? action,
  bool persist = false,
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.clearSnackBars();
  messenger.showSnackBar(
    SnackBar(
      content: Text(message),
      duration: duration,
      persist: persist,
      action: action,
    ),
  );
}
