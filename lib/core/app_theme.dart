import 'package:flutter/material.dart';

class AppColors {
  static const navy = Color(0xFF14243A);
  static const navyDark = Color(0xFF0D1929);
  static const gold = Color(0xFFC6A66B);
  static const goldLight = Color(0xFFE5D3AD);
  static const income = Color(0xFF159A76);
  static const expense = Color(0xFFD85C65);
  static const transfer = Color(0xFF6685C5);
  static const warning = Color(0xFFD69A3A);
}

ThemeData buildAppTheme({required bool dark}) {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.navy,
    brightness: dark ? Brightness.dark : Brightness.light,
    primary: AppColors.navy,
    secondary: AppColors.gold,
    surface: dark ? const Color(0xFF192534) : Colors.white,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? const Color(0xFF101923) : const Color(0xFFF6F7F9),
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? const Color(0xFF101923) : const Color(0xFFF6F7F9),
      foregroundColor: dark ? Colors.white : AppColors.navy,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: dark ? Colors.white : AppColors.navy,
        fontSize: 21,
        fontWeight: FontWeight.w800,
      ),
    ),
    textTheme: ThemeData(brightness: dark ? Brightness.dark : Brightness.light).textTheme.apply(
      bodyColor: dark ? const Color(0xFFF4F6F9) : const Color(0xFF17243A),
      displayColor: dark ? const Color(0xFFF4F6F9) : const Color(0xFF17243A),
      fontFamily: 'Roboto',
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF223144) : const Color(0xFFEFF1F5),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: AppColors.gold, width: 1.4),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerColor: dark ? const Color(0xFF344255) : const Color(0xFFE6E9EF),
  );
}
