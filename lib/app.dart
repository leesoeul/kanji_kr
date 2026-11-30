import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/l10n/generated/app_localizations.dart';
import 'core/providers.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/web_theme_color.dart';
import 'shared/models/study_list.dart';

/// 루트 위젯. 라우터·테마·로케일을 여기서 묶는다.
///
/// 다크 모드는 [studyPrefsProvider]와 연동한다 (학습 화면 해 아이콘).
/// ja ARB는 있지만 UI locale은 한국어로 고정한다.
class KanjiKrApp extends ConsumerWidget {
  const KanjiKrApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final prefs = ref.watch(studyPrefsProvider);
    final word = ref.watch(studySessionProvider).kind == EntryKind.word;
    updateWebThemeColor(prefs.isDark ? '#121316' : '#F4F5F7');

    return MaterialApp.router(
      title: '하루 탄고',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: prefs.isDark ? ThemeMode.dark : ThemeMode.light,
      locale: const Locale('ko'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: router,
      builder: (context, child) {
        var page = child ?? const SizedBox.shrink();
        // 웹만 헤더를 상태바 그라데이션 아래로 10px 내린다.
        // 앱 전체를 Padding하면 하단 탭도 같이 올라가므로, AppBar·SafeArea가
        // 쓰는 상단 inset만 키운다. 네이티브 inset은 그대로다.
        if (kIsWeb) {
          final media = MediaQuery.of(context);
          page = MediaQuery(
            data: media.copyWith(
              padding: media.padding.copyWith(top: media.padding.top + 10),
              viewPadding: media.viewPadding.copyWith(
                top: media.viewPadding.top + 10,
              ),
            ),
            child: page,
          );
        }
        if (!word) {
          return page;
        }
        return Theme(
          data: AppTheme.wordOverlay(Theme.of(context)),
          child: page,
        );
      },
    );
  }
}
