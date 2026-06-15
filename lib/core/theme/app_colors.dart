import 'package:flutter/material.dart';

class AppColors {
  // Brand Colors
  static const Color primary = Color(0xFF0080C2);      // Blue
  static const Color primaryDark = Color(0xFF000074);  // Dark Blue
  static const Color primaryDeep = Color(0xFF000D6B);  // Deep Navy

  // Gradients
  static const List<Color> brandGradient = [
    Color(0xFF000D6B),
    Color(0xFF000074),
    Color(0xFF0080C2),
  ];

  static const List<Color> brandGradientLight = [
    Color(0xFF0080C2),
    Color(0xFF000074),
  ];

  // Secondary
  static const Color secondary = Color(0xFF0080C2);
  static const Color accent = Color(0xFF00A8FF);

  // Background
  static const Color backgroundLight = Color(0xFFF0F4FF);
  static const Color backgroundDark = Color(0xFF050A1A);

  // Surface
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceDark = Color(0xFF0D1533);

  // Text
  static const Color textLight = Color(0xFF000D6B);
  static const Color textDark = Color(0xFFF5F5F5);
  static const Color textGrey = Color(0xFF757575);

  // Status
  static const Color success = Color(0xFF4CAF50);
  static const Color error = Color(0xFFE53935);
  static const Color warning = Color(0xFFFFB300);
}
