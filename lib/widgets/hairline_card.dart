import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'frost_widgets.dart';

/// Frosted liquid-glass card container matching the Rose Mist × Arctic Graphite theme.
/// Preserves the original class name & parameters for seamless compatibility.
class HairlineCard extends StatelessWidget {
  const HairlineCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.backgroundColor,
    this.borderColor,
    this.radius = 18,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FrostSurface(
        padding: padding,
        radius: radius,
        blurSigma: 14,
        fillColor: backgroundColor ?? AppColors.glassFill,
        borderColor: borderColor ?? AppColors.glassRim,
        child: child,
      ),
    );
  }
}
