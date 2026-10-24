/// Design tokens, mirrored from the Figma variables (PRD §10.4).
///
/// Screens never hard-code colours, sizes or fonts — they come from here.
library;

import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const ink900 = Color(0xFF0E1525);
  static const ink700 = Color(0xFF1F2A3D);

  static const canvas = Color(0xFFF7F5F1);
  static const surface = Color(0xFFFFFFFF);
  static const subtle = Color(0xFFEFECE6);
  static const border = Color(0xFFE7E2D9);

  static const textPrimary = Color(0xFF0E1525);
  static const textSecondary = Color(0xFF5A6170);
  static const textTertiary = Color(0xFF9097A3);
  static const textOnDark = Color(0xFFFFFFFF);

  /// Pro only.
  static const gold = Color(0xFFC9A24D);
  static const goldTint = Color(0xFFF6EEDB);

  static const verified = Color(0xFF0B7A57);
  static const verifiedTint = Color(0xFFE4F2EC);
  static const likely = Color(0xFF2350C4);
  static const likelyTint = Color(0xFFE7EDFA);
  static const multiple = Color(0xFFA8670F);
  static const multipleTint = Color(0xFFF8EEDD);
  static const used = Color(0xFF9C2A62);
  static const usedTint = Color(0xFFF6E7EF);
  static const conflict = Color(0xFF5B3CC4);
  static const conflictTint = Color(0xFFEEEAFB);
  static const predates = Color(0xFF5F6878);
  static const predatesTint = Color(0xFFEDEEF1);
  static const none = Color(0xFFB42A2A);
  static const noneTint = Color(0xFFF8E7E5);
}

class AppRadii {
  AppRadii._();

  static const card = 16.0;
  static const button = 16.0;
  static const field = 14.0;
  static const pill = 999.0;
}

class AppSpacing {
  AppSpacing._();

  /// Screen padding (Figma: 16 on the 360 dp frame).
  static const screen = 16.0;
  static const buttonHeight = 54.0;
  static const minTouch = 48.0;
}

class AppShadows {
  AppShadows._();

  /// y 4, blur 16, 5 % ink (§10.4).
  static const card = [
    BoxShadow(
      color: Color(0x0D0E1525),
      offset: Offset(0, 4),
      blurRadius: 16,
    ),
  ];
}

/// Plus Jakarta Sans scale (§10.4). Heights are `lineHeight / fontSize`.
class AppText {
  AppText._();

  static const _family = 'PlusJakartaSans';

  static TextStyle _s(
    double size,
    FontWeight weight,
    double line, {
    double spacing = 0,
    Color color = AppColors.textPrimary,
  }) =>
      TextStyle(
        fontFamily: _family,
        fontSize: size,
        fontWeight: weight,
        height: line / size,
        letterSpacing: spacing,
        color: color,
      );

  static final display = _s(28, FontWeight.w800, 34, spacing: -0.6);
  static final amount = _s(32, FontWeight.w800, 38, spacing: -1);
  static final h1 = _s(22, FontWeight.w700, 28, spacing: -0.4);
  static final h2 = _s(18, FontWeight.w700, 24, spacing: -0.2);
  static final title = _s(16, FontWeight.w600, 22, spacing: -0.1);
  static final body = _s(15, FontWeight.w400, 22);
  static final bodyMedium = _s(15, FontWeight.w500, 22);
  static final small = _s(13, FontWeight.w400, 18);
  static final smallMedium = _s(13, FontWeight.w500, 18);
  static final caption = _s(12, FontWeight.w500, 16);
  static final overline = _s(11, FontWeight.w700, 14, spacing: 0.8);
  static final button = _s(15, FontWeight.w700, 20);
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.ink900,
    brightness: Brightness.light,
  ).copyWith(
    primary: AppColors.ink900,
    onPrimary: AppColors.textOnDark,
    surface: AppColors.surface,
    onSurface: AppColors.textPrimary,
    error: AppColors.none,
    outline: AppColors.border,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'PlusJakartaSans',
    scaffoldBackgroundColor: AppColors.canvas,
    splashFactory: InkSparkle.splashFactory,
    textTheme: TextTheme(
      displaySmall: AppText.display,
      headlineSmall: AppText.h1,
      titleLarge: AppText.h2,
      titleMedium: AppText.title,
      bodyLarge: AppText.body,
      bodyMedium: AppText.body,
      bodySmall: AppText.small,
      labelLarge: AppText.button,
      labelSmall: AppText.caption,
    ),
    dividerColor: AppColors.border,
    dividerTheme: const DividerThemeData(
      color: AppColors.border,
      thickness: 1,
      space: 1,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink900,
      contentTextStyle: AppText.smallMedium.copyWith(color: AppColors.textOnDark),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.field),
      ),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
      },
    ),
  );
}
