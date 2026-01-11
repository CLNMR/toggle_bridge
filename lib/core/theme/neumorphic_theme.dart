import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

enum NeuDepth {
  flat,
  convex,
  concave,
  pressed,
}

class NeuStyle {
  final double depth;
  final double intensity;
  final double blur;
  final Color? color;
  final NeuDepth shape;
  final BorderRadius? borderRadius;

  const NeuStyle({
    this.depth = 4,
    this.intensity = 0.5,
    this.blur = 8,
    this.color,
    this.shape = NeuDepth.convex,
    this.borderRadius,
  });

  NeuStyle copyWith({
    double? depth,
    double? intensity,
    double? blur,
    Color? color,
    NeuDepth? shape,
    BorderRadius? borderRadius,
  }) {
    return NeuStyle(
      depth: depth ?? this.depth,
      intensity: intensity ?? this.intensity,
      blur: blur ?? this.blur,
      color: color ?? this.color,
      shape: shape ?? this.shape,
      borderRadius: borderRadius ?? this.borderRadius,
    );
  }

  static const NeuStyle button = NeuStyle(
    depth: 4,
    intensity: 0.5,
    blur: 8,
    shape: NeuDepth.convex,
  );

  static const NeuStyle buttonPressed = NeuStyle(
    depth: 2,
    intensity: 0.3,
    blur: 4,
    shape: NeuDepth.pressed,
  );

  static const NeuStyle card = NeuStyle(
    depth: 6,
    intensity: 0.4,
    blur: 12,
    shape: NeuDepth.convex,
  );

  static const NeuStyle inset = NeuStyle(
    depth: 3,
    intensity: 0.4,
    blur: 6,
    shape: NeuDepth.pressed,
  );

  static const NeuStyle flat = NeuStyle(
    depth: 0,
    intensity: 0,
    blur: 0,
    shape: NeuDepth.flat,
  );
}

class NeuTheme {
  static BoxDecoration decoration({
    NeuStyle style = const NeuStyle(),
    Color? backgroundColor,
  }) {
    final baseColor = backgroundColor ?? AppColors.background;
    final borderRadius = style.borderRadius ?? BorderRadius.circular(12);

    if (style.shape == NeuDepth.flat || style.depth == 0) {
      return BoxDecoration(
        color: baseColor,
        borderRadius: borderRadius,
      );
    }

    final isPressed = style.shape == NeuDepth.pressed;
    final offset = Offset(style.depth, style.depth);

    return BoxDecoration(
      color: baseColor,
      borderRadius: borderRadius,
      boxShadow: isPressed
          ? [
              // Inner shadow effect (using negative spread)
              BoxShadow(
                color: AppColors.shadowDark.withValues(alpha: style.intensity),
                offset: offset,
                blurRadius: style.blur,
              ),
              BoxShadow(
                color: AppColors.shadowLight.withValues(alpha: style.intensity),
                offset: -offset,
                blurRadius: style.blur,
              ),
            ]
          : [
              // Outer shadow (convex)
              BoxShadow(
                color: AppColors.shadowDark.withValues(alpha: style.intensity),
                offset: offset,
                blurRadius: style.blur,
              ),
              BoxShadow(
                color: AppColors.shadowLight.withValues(alpha: style.intensity * 1.5),
                offset: -offset,
                blurRadius: style.blur,
              ),
            ],
    );
  }

  static BoxDecoration pressedDecoration({
    NeuStyle style = const NeuStyle(),
    Color? backgroundColor,
  }) {
    final baseColor = backgroundColor ?? AppColors.background;
    final borderRadius = style.borderRadius ?? BorderRadius.circular(12);
    final offset = Offset(style.depth * 0.5, style.depth * 0.5);

    return BoxDecoration(
      color: baseColor,
      borderRadius: borderRadius,
      boxShadow: [
        BoxShadow(
          color: AppColors.shadowDark.withValues(alpha: style.intensity * 0.8),
          offset: offset,
          blurRadius: style.blur * 0.5,
          spreadRadius: -2,
        ),
        BoxShadow(
          color: AppColors.shadowLight.withValues(alpha: style.intensity),
          offset: -offset,
          blurRadius: style.blur * 0.5,
          spreadRadius: -2,
        ),
      ],
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.light(
        primary: AppColors.accent,
        secondary: AppColors.accentLight,
        surface: AppColors.background,
        error: AppColors.error,
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 48,
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
          letterSpacing: -1.5,
        ),
        displayMedium: TextStyle(
          fontSize: 36,
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
          letterSpacing: -1,
        ),
        displaySmall: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        headlineMedium: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        headlineSmall: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        titleLarge: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          color: AppColors.textPrimary,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          color: AppColors.textSecondary,
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          color: AppColors.textMuted,
        ),
        labelLarge: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        iconTheme: IconThemeData(
          color: AppColors.textPrimary,
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.background,
        selectedItemColor: AppColors.accent,
        unselectedItemColor: AppColors.textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
    );
  }
}
