import 'package:flutter/material.dart';

ThemeData appTheme(Brightness brightness) => ThemeData(
      colorSchemeSeed: Colors.teal,
      brightness: brightness,
      cardTheme: const CardThemeData(
        margin: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        clipBehavior: Clip.antiAlias,
      ),
      inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
