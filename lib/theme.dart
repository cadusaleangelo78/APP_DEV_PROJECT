import 'package:flutter/material.dart';

const ink = Color(0xFF20383D);
const muted = Color(0xFF84938F);
const green = Color(0xFF299B87);
const greenDark = Color(0xFF207F70);
const mint = Color(0xFFE9F5EF);
const canvas = Color(0xFFF7F8F6);
const line = Color(0xFFE8EEEA);
const incomeColor = Color(0xFF258D75);
const expenseColor = Color(0xFFBD765C);

ThemeData buildTrackFlowTheme() {
  final colorScheme = ColorScheme.fromSeed(
    seedColor: green,
    primary: green,
    surface: Colors.white,
    error: const Color(0xFFB84F40),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: canvas,
    fontFamily: 'Roboto',
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: ink,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      labelStyle: const TextStyle(color: muted, fontSize: 13),
      hintStyle: const TextStyle(color: Color(0xFFADB8B3), fontSize: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: green, width: 1.4),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(0, 48),
        foregroundColor: Colors.white,
        backgroundColor: green,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 44),
        foregroundColor: greenDark,
        side: const BorderSide(color: line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
      ),
    ),
  );
}

ThemeData buildTrackFlowDarkTheme() {
  final base = buildTrackFlowTheme();
  return base.copyWith(
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: green,
      brightness: Brightness.dark,
      primary: const Color(0xFF69CDB5),
      surface: const Color(0xFF26363A),
    ),
    scaffoldBackgroundColor: const Color(0xFF17272B),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF203338),
      foregroundColor: Colors.white,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    inputDecorationTheme: base.inputDecorationTheme.copyWith(
      filled: true,
      fillColor: const Color(0xFF26363A),
      labelStyle: const TextStyle(color: Color(0xFFB5C6C1), fontSize: 13),
      hintStyle: const TextStyle(color: Color(0xFF9BAEAA), fontSize: 13),
    ),
  );
}
