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
/// 테마를 직접 고른 기록이 없으면 [ThemeMode.system].
/// ja ARB는 있지만 UI locale은 한국어로 고정한다.
class KanjiKrApp extends ConsumerStatefulWidget {
  const KanjiKrApp({super.key});

  @override
  ConsumerState<KanjiKrApp> createState() => _KanjiKrAppState();
}

class _KanjiKrAppState extends ConsumerState<KanjiKrApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    setState(() {});
  }

  bool _resolvedDark(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.dark:
        return true;
      case ThemeMode.light:
        return false;
      case ThemeMode.system:
        return WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark;
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final prefs = ref.watch(studyPrefsProvider);
    final word = ref.watch(studySessionProvider).kind == EntryKind.word;
    updateWebThemeColor(
      _resolvedDark(prefs.themeMode) ? '#121316' : '#F4F5F7',
    );

    return MaterialApp.router(
      title: '하루 탄고',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: prefs.themeMode,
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
