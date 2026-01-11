import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';

class ColorUtils {
  static Color parseHexColor(String? hexString, {Color fallback = Colors.blue}) {
    if (hexString == null || hexString.isEmpty) {
      return fallback;
    }

    String hex = hexString.replaceFirst('#', '');

    if (hex.length == 6) {
      hex = 'FF$hex';
    }

    try {
      return Color(int.parse(hex, radix: 16));
    } catch (e) {
      return fallback;
    }
  }

  static String colorToHex(Color color, {bool includeHash = true}) {
    final hex = color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2);
    return includeHash ? '#$hex' : hex;
  }

  static Color getContrastingTextColor(Color backgroundColor) {
    // Calculate relative luminance
    final r = backgroundColor.r / 255;
    final g = backgroundColor.g / 255;
    final b = backgroundColor.b / 255;

    final luminance = 0.299 * r + 0.587 * g + 0.114 * b;

    return luminance > 0.5 ? Colors.black87 : Colors.white;
  }

  static Color lighten(Color color, [double amount = 0.1]) {
    assert(amount >= 0 && amount <= 1);

    final hsl = HSLColor.fromColor(color);
    final lightness = (hsl.lightness + amount).clamp(0.0, 1.0);

    return hsl.withLightness(lightness).toColor();
  }

  static Color darken(Color color, [double amount = 0.1]) {
    assert(amount >= 0 && amount <= 1);

    final hsl = HSLColor.fromColor(color);
    final lightness = (hsl.lightness - amount).clamp(0.0, 1.0);

    return hsl.withLightness(lightness).toColor();
  }

  static Color withAlpha(Color color, double alpha) {
    return color.withValues(alpha: alpha.clamp(0.0, 1.0));
  }

  static Color getTogglProjectColor(String? colorString) {
    return AppColors.parseTogglColor(colorString);
  }

  static List<Color> get projectColorPalette {
    return AppColors.togglColors.values.toList();
  }

  static BoxDecoration projectColorIndicator(String? color, {double size = 12}) {
    return BoxDecoration(
      color: parseHexColor(color),
      shape: BoxShape.circle,
    );
  }
}

extension ColorExtension on Color {
  Color get contrasting => ColorUtils.getContrastingTextColor(this);
  Color lighter([double amount = 0.1]) => ColorUtils.lighten(this, amount);
  Color darker([double amount = 0.1]) => ColorUtils.darken(this, amount);
}
