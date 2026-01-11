import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/neumorphic_theme.dart';

class NeuContainer extends StatelessWidget {
  final Widget? child;
  final NeuStyle style;
  final Color? color;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;

  const NeuContainer({
    super.key,
    this.child,
    this.style = const NeuStyle(),
    this.color,
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveStyle = borderRadius != null
        ? style.copyWith(borderRadius: borderRadius)
        : style;

    return Container(
      width: width,
      height: height,
      margin: margin,
      padding: padding,
      decoration: NeuTheme.decoration(
        style: effectiveStyle,
        backgroundColor: color ?? AppColors.background,
      ),
      child: child,
    );
  }
}

class NeuInsetContainer extends StatelessWidget {
  final Widget? child;
  final Color? color;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;

  const NeuInsetContainer({
    super.key,
    this.child,
    this.color,
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    return NeuContainer(
      style: NeuStyle.inset.copyWith(borderRadius: borderRadius),
      color: color,
      padding: padding,
      margin: margin,
      width: width,
      height: height,
      child: child,
    );
  }
}
