import 'package:flutter/material.dart';

/// Shared palette and touch target sizes for both screens.
const ink = Color(0xff153e36),
    green = Color(0xff006950),
    paper = Color(0xfff7f8f3),
    muted = Color(0xff586b65);
const amber = Color(0xffffc463);

final fieldlogTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(seedColor: green)
      .copyWith(primary: green, surface: paper, onSurface: ink),
  scaffoldBackgroundColor: paper,
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(56),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
    ),
  ),
);
