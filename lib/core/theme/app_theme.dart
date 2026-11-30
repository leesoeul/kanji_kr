import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// 사쿠라 핑크 테마. 라이트는 블러시 배경, 다크는 seed에서 만든 ColorScheme.
///
/// 카드 테두리·정답 버튼·진행 pill 색은 학습 화면에서 상수로 직접 참조한다.
class AppTheme {
  static const Color blushBg = Color(0xFFFFF4F7);
  static const Color meaningPink = Color(0xFFE85A7B);
  static const Color cardBorder = Color(0xFFE8C4CE);
  static const Color answerPill = Color(0xFFFFB4C8);
  static const Color progressPill = Color(0xFFFFE0EA);
  static const Color sakura = Color(0xFFF48FB1);
  static const Color creamCard = Color(0xFFFFFBFC);
  static const Color _seed = Color(0xFFF48FB1);

  /// 종류를 고른 뒤 탭 화면 배경. 다크는 쿨 다크그레이.
  static const Color pageBg = Color(0xFFF4F5F7);
  static const Color darkBg = Color(0xFF121316);
  static const Color darkCard = Color(0xFF1E2025);
  static const Color darkLine = Color(0xFF2C2F36);
  static const Color hairline = Color(0xFFE5E7EB);
  static const Color chevron = Color(0xFF9CA3AF);
  static const Color ink = Color(0xFF1F2937);

  static const Color kanjiAccent = Color(0xFFD45D79);
  static const Color kanjiSoft = Color(0xFFFCEEF1);
  static const Color wordAccent = Color(0xFF2B8A6E);
  static const Color wordSoft = Color(0xFFE3F5EE);

  /// 단어 모드에서 Material 기본색(커서, 포커스, 로딩, 대화창)이 한자 로즈로 남지 않게 덮는다.
  static ThemeData wordOverlay(ThemeData base) {
    const accent = wordAccent;
    final dark = base.brightness == Brightness.dark;
    final dialog = dark ? base.colorScheme.surfaceContainerHigh : Colors.white;
    return base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        primary: accent,
        secondary: accent,
        surfaceTint: Colors.transparent,
        surfaceContainerLowest: dialog,
        surfaceContainerLow: dialog,
        surfaceContainer: dialog,
        surfaceContainerHigh: dialog,
        surfaceContainerHighest: dark
            ? base.colorScheme.surfaceContainerHighest
            : pageBg,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: accent,
        selectionColor: accent.withValues(alpha: 0.28),
        selectionHandleColor: accent,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: accent),
    );
  }

  /// 라이트는 회색 배경, 다크는 쿨 다크그레이.
  static Color screenBackground(BuildContext context) {
    if (Theme.of(context).brightness == Brightness.dark) {
      return darkBg;
    }
    return pageBg;
  }

  /// 제목·헤더 아이콘. 라이트는 먹색, 다크는 흰색.
  static Color inkColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? Colors.white
        : ink;
  }

  /// 한자/단어 포인트. 하단 탭, 모드 배지, 장수에만 쓴다.
  static ({Color accent, Color soft}) modeColors(
    BuildContext context, {
    required bool word,
  }) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (word) {
      return (
        accent: wordAccent,
        soft: dark ? wordAccent.withValues(alpha: 0.22) : wordSoft,
      );
    }
    return (
      accent: kanjiAccent,
      soft: dark ? kanjiAccent.withValues(alpha: 0.22) : kanjiSoft,
    );
  }

  /// 학습·퀴즈·검색에서 쓰는 포인트. 단어는 민트, 한자는 더스티 로즈.
  static Tone tone(BuildContext context, {required bool word}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (!word) {
      return Tone(
        accent: kanjiAccent,
        border: dark ? const Color(0xFFA86E80) : const Color(0xFFE8C4CE),
        fill: dark ? const Color(0xFF5C3342) : const Color(0xFFF6D5DE),
        soft: dark ? kanjiAccent.withValues(alpha: 0.22) : kanjiSoft,
        icon: dark ? const Color(0xFFE08A9E) : kanjiAccent,
        ink: dark ? const Color(0xFFF6D5DE) : const Color(0xFF7A3048),
        locked: dark ? const Color(0xFF3A242C) : kanjiSoft,
      );
    }
    return Tone(
      accent: dark ? const Color(0xFF8FCBB4) : wordAccent,
      border: dark ? const Color(0xFF4E8F7A) : const Color(0xFFC5E6D8),
      fill: dark ? const Color(0xFF2F5C4E) : const Color(0xFFB7E4D4),
      soft: dark ? wordAccent.withValues(alpha: 0.28) : wordSoft,
      icon: dark ? const Color(0xFF8FCBB4) : const Color(0xFF5EAF96),
      ink: dark ? const Color(0xFFD7F3EA) : const Color(0xFF1E5C48),
      locked: dark ? const Color(0xFF1A3330) : const Color(0xFFF3FBF8),
    );
  }

  /// 라이트는 크림 카드, 다크는 슬레이트 카드.
  static Color cardColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? darkCard
        : creamCard;
  }

  /// 카드 테두리. 다크는 슬레이트, 라이트는 연한 회색.
  static Color cardLine(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? darkLine : hairline;
  }

  /// 크림 카드 + 핑크 테두리. 모서리만 화면마다 다르다.
  static BoxDecoration softCard(
    BuildContext context, {
    double radius = 28,
    double borderWidth = 2,
    Color? borderColor,
  }) {
    return BoxDecoration(
      color: cardColor(context),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor ?? cardBorder, width: borderWidth),
    );
  }

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: Brightness.light,
    );
    return _base(
      scheme.copyWith(
        surface: pageBg,
        primary: kanjiAccent,
        secondary: kanjiAccent,
      ),
      pageBg,
    );
  }

  static ThemeData get dark {
    const surfaces = darkCard;
    final scheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: Brightness.dark,
    ).copyWith(
      surface: darkBg,
      surfaceTint: Colors.transparent,
      onSurface: const Color(0xFFF3F4F6),
      primary: kanjiAccent,
      secondary: kanjiAccent,
      surfaceContainerLowest: darkBg,
      surfaceContainerLow: surfaces,
      surfaceContainer: surfaces,
      surfaceContainerHigh: surfaces,
      surfaceContainerHighest: surfaces,
      outline: darkLine,
      outlineVariant: darkLine,
    );
    return _base(scheme, darkBg, nav: surfaces);
  }

  static ThemeData _base(ColorScheme scheme, Color scaffold, {Color? nav}) {
    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      scaffoldBackgroundColor: scaffold,
      // 웹 Safari/PWA는 브라우저가 엣지 스와이프 뒤로가기를 그린다.
      // Cupertino 슬라이드를 같이 쓰면 전환과 pop이 한 번씩 더 일어난다.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: ZoomPageTransitionsBuilder(),
          TargetPlatform.iOS: _WebAwarePageTransition(),
          TargetPlatform.macOS: _WebAwarePageTransition(),
          TargetPlatform.linux: ZoomPageTransitionsBuilder(),
          TargetPlatform.windows: ZoomPageTransitionsBuilder(),
          TargetPlatform.fuchsia: ZoomPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        centerTitle: true,
        backgroundColor: scaffold,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: const CardThemeData(
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: const DialogThemeData(
        surfaceTintColor: Colors.transparent,
      ),
      fontFamily: GoogleFonts.kleeOne().fontFamily,
      fontFamilyFallback: [
        GoogleFonts.gowunDodum().fontFamily!,
      ],
      bottomSheetTheme: const BottomSheetThemeData(
        surfaceTintColor: Colors.transparent,
        dragHandleColor: Color(0xFFD1D5DB),
        elevation: 0,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: scheme.brightness == Brightness.dark
            ? const Color(0xFF2C2F36)
            : const Color(0xFF4B5563),
        contentTextStyle: TextStyle(
          color: Colors.white,
          fontFamily: GoogleFonts.kleeOne().fontFamily,
          fontFamilyFallback: [
            GoogleFonts.gowunDodum().fontFamily!,
          ],
          fontSize: 13,
          fontWeight: FontWeight.w500,
          height: 1.35,
        ),
        behavior: SnackBarBehavior.floating,
        elevation: scheme.brightness == Brightness.dark ? 0 : 3,
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: nav ?? scaffold,
        indicatorColor: kanjiSoft.withValues(alpha: 0.9),
        labelTextStyle: WidgetStateProperty.all(
          TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: scheme.onSurface,
          ),
        ),
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 96,
          fontWeight: FontWeight.w500,
          height: 1.1,
        ),
        headlineMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.w600),
        titleLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
        bodyLarge: TextStyle(fontSize: 16, height: 1.5),
        bodyMedium: TextStyle(fontSize: 14, height: 1.5),
      ),
    );
  }
}

/// 웹에서는 즉시 전환, 앱에서는 iOS 슬라이드.
class _WebAwarePageTransition extends PageTransitionsBuilder {
  const _WebAwarePageTransition();

  static const PageTransitionsBuilder _native = CupertinoPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (kIsWeb) {
      return child;
    }
    return _native.buildTransitions(
      route,
      context,
      animation,
      secondaryAnimation,
      child,
    );
  }
}

/// 한자(핑크)와 단어(민트)가 같은 역할로 나눠 쓰는 색.
class Tone {
  const Tone({
    required this.accent,
    required this.border,
    required this.fill,
    required this.soft,
    required this.icon,
    required this.ink,
    required this.locked,
  });

  final Color accent;
  final Color border;
  final Color fill;
  final Color soft;
  final Color icon;
  final Color ink;
  final Color locked;
}
