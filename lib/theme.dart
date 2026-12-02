import 'package:flutter/material.dart';

/// Цвета и тема приложения.
class AppColors {
  static const Color bg = Color(0xFFF1F0FA);
  static const Color outer = Color(0xFFE7E6F8);
  static const Color primary = Color(0xFF5B4FD6);
  static const Color primarySoft = Color(0xFFECEAFF);
  static const Color primaryBorder = Color(0xFFC5BEFA);
  static const Color ink = Color(0xFF111C36);
  static const Color text = Color(0xFF202C44);
  static const Color muted = Color(0xFF7A8498);
  static const Color border = Color(0xFFE6E4F7);
  static const Color green = Color(0xFF149A78);
  static const Color greenSoft = Color(0xFFE8F9F3);
  static const Color mint = Color(0xFF36CDA5);
  static const Color greySoft = Color(0xFFF1F2F6);
  static const Color greyBar = Color(0xFFB4B7C7);
  static const Color track = Color(0xFFEFF1F6);
  static const Color heroStart = Color(0xFF4A3FD6);
  static const Color heroEnd = Color(0xFF7B6CF0);
}

/// Имя шрифта из pubspec.yaml. Один и тот же файл шрифта используется на всех платформах.
const String kFontFamily = 'AppFont';

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    fontFamily: kFontFamily,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
    ),
    scaffoldBackgroundColor: AppColors.bg,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      foregroundColor: AppColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      labelTextStyle: MaterialStateProperty.resolveWith((states) {
        final on = states.contains(MaterialState.selected);
        return TextStyle(
          fontSize: 11,
          fontWeight: on ? FontWeight.w700 : FontWeight.w500,
          color: on ? AppColors.primary : AppColors.muted,
        );
      }),
      iconTheme: MaterialStateProperty.resolveWith((states) {
        return IconThemeData(
          color: states.contains(MaterialState.selected) ? AppColors.primary : AppColors.muted,
        );
      }),
    ),
  );
}
