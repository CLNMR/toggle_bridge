import 'package:flutter/material.dart';

class AppColors {
  // Neumorphic base colors
  static const Color background = Color(0xFFE0E5EC);
  static const Color backgroundDark = Color(0xFFD1D9E6);
  static const Color backgroundLight = Color(0xFFF0F5FC);

  // Shadows for neumorphism
  static const Color shadowDark = Color(0xFFA3B1C6);
  static const Color shadowLight = Color(0xFFFFFFFF);

  // Text colors
  static const Color textPrimary = Color(0xFF2D3748);
  static const Color textSecondary = Color(0xFF718096);
  static const Color textMuted = Color(0xFFA0AEC0);

  // Accent colors
  static const Color accent = Color(0xFF667EEA);
  static const Color accentLight = Color(0xFF7C91F9);
  static const Color accentDark = Color(0xFF5A67D8);

  // Status colors
  static const Color success = Color(0xFF48BB78);
  static const Color warning = Color(0xFFED8936);
  static const Color error = Color(0xFFF56565);
  static const Color info = Color(0xFF4299E1);

  // Timer active color
  static const Color timerActive = Color(0xFF48BB78);
  static const Color timerInactive = Color(0xFFA0AEC0);

  // Toggl project colors (mapping from Toggl's color IDs)
  static const Map<int, Color> togglColors = {
    0: Color(0xFF06AAF5),
    1: Color(0xFFE36A00),
    2: Color(0xFFD94182),
    3: Color(0xFFBF7000),
    4: Color(0xFF2DA608),
    5: Color(0xFFC9806B),
    6: Color(0xFF6A5BCD),
    7: Color(0xFF465BB3),
    8: Color(0xFF990099),
    9: Color(0xFFC7AF14),
    10: Color(0xFF566614),
    11: Color(0xFF003399),
    12: Color(0xFF1B1340),
    13: Color(0xFF525266),
    14: Color(0xFF991102),
  };

  // Parse color string from Toggl API
  static Color parseTogglColor(String? colorString) {
    if (colorString == null || colorString.isEmpty) {
      return togglColors[0]!;
    }
    // Remove # if present and parse hex
    final hex = colorString.replaceFirst('#', '');
    if (hex.length == 6) {
      return Color(int.parse('FF$hex', radix: 16));
    }
    return togglColors[0]!;
  }
}
