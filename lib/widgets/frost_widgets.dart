import 'dart:ui';

import 'package:flutter/material.dart';

import '../services/media_validator.dart';
import '../theme/app_theme.dart';

/// Ambient Rose Mist × Arctic Graphite backdrop (#F5EDF1 -> #FBF6F8 -> #E6DCE2)
/// with soft glacial mist orbs for subtle frosted-glass depth.
class GlacialBackdrop extends StatelessWidget {
  const GlacialBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.mistTop,
            AppColors.mistMid,
            AppColors.mistBottom,
          ],
          stops: [0.0, 0.52, 1.0],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -110,
            right: -70,
            child: IgnorePointer(
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.roseQuartz.withAlpha(42),
                      AppColors.roseQuartz.withAlpha(0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -90,
            left: -80,
            child: IgnorePointer(
              child: Container(
                width: 320,
                height: 320,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.graphiteLight.withAlpha(24),
                      AppColors.graphiteLight.withAlpha(0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Apple Liquid Glass inspired frosted surface with translucent fill,
/// BackdropFilter blur, specular highlight rim, and delicate graphite shadow.
class FrostSurface extends StatelessWidget {
  const FrostSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 18,
    this.blurSigma = 16,
    this.fillColor,
    this.borderColor,
    this.shadowOpacity = 0.045,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double blurSigma;
  final Color? fillColor;
  final Color? borderColor;
  final double shadowOpacity;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withOpacity(shadowOpacity),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: fillColor ?? AppColors.glassFill,
              borderRadius: borderRadius,
              border: Border.all(
                color: borderColor ?? AppColors.glassRim,
                width: 1,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Tactile press-feedback wrapper with gentle spring-like scale animation.
class SpringPress extends StatefulWidget {
  const SpringPress({
    super.key,
    required this.child,
    this.onTap,
    this.enabled = true,
    this.scaleDown = 0.965,
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool enabled;
  final double scaleDown;

  @override
  State<SpringPress> createState() => _SpringPressState();
}

class _SpringPressState extends State<SpringPress> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.enabled && widget.onTap != null;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapDown: active ? (_) => setState(() => _pressed = true) : null,
      onTapUp: active ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: active ? () => setState(() => _pressed = false) : null,
      onTap: active ? widget.onTap : null,
      child: AnimatedScale(
        scale: _pressed ? widget.scaleDown : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Compact live indicator showing serialized report size vs 4.5 MB safe Web quota.
class StorageQuotaBar extends StatelessWidget {
  const StorageQuotaBar({
    super.key,
    required this.usedBytes,
    this.photoCount,
  });

  final int usedBytes;
  final int? photoCount;

  @override
  Widget build(BuildContext context) {
    const quota = MediaValidator.storageHardLimitBytes;
    final ratio = (usedBytes / quota).clamp(0.0, 1.0);
    final usedMb = (usedBytes / (1024 * 1024)).toStringAsFixed(2);
    const maxMb = '4.50';

    final Color barColor;
    final String statusText;
    if (usedBytes >= MediaValidator.storageHardLimitBytes) {
      barColor = AppColors.damaged;
      statusText = '已达上限';
    } else if (usedBytes >= MediaValidator.storageWarningBytes) {
      barColor = AppColors.worn;
      statusText = '接近上限';
    } else {
      barColor = AppColors.good;
      statusText = '空间充足';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                photoCount == null
                    ? '本地存储空间：$usedMb MB / $maxMb MB'
                    : '本地存储：$usedMb / $maxMb MB（$photoCount/${MediaValidator.maxTotalPhotos} 张照片）',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.muted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: barColor.withAlpha(26),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                statusText,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: barColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 6,
            backgroundColor: AppColors.hairline.withAlpha(180),
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
          ),
        ),
      ],
    );
  }
}
