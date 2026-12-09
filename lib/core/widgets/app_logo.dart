import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Official App Logo Widget for Jurnalku
/// Displays the logo image located in assets/images/jurnalku.jpeg (or assets/jurnalku.jpeg)
class AppLogo extends StatelessWidget {
  final double size;
  final double? width;
  final double? height;
  final double borderRadius;
  final List<BoxShadow>? boxShadow;
  final BoxBorder? border;
  final BoxFit fit;

  const AppLogo({
    super.key,
    this.size = 72,
    this.width,
    this.height,
    this.borderRadius = 18,
    this.boxShadow,
    this.border,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveWidth = width ?? size;
    final effectiveHeight = height ?? size;

    return Container(
      width: effectiveWidth,
      height: effectiveHeight,
      decoration: BoxDecoration(
        color: AppTheme.primary,
        borderRadius: BorderRadius.circular(borderRadius),
        border: border,
        boxShadow: boxShadow ?? [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Image.asset(
          'assets/images/jurnalku.jpeg',
          width: effectiveWidth,
          height: effectiveHeight,
          fit: fit,
          errorBuilder: (_, __, ___) => Image.asset(
            'assets/jurnalku.jpeg',
            width: effectiveWidth,
            height: effectiveHeight,
            fit: fit,
            errorBuilder: (_, __, ___) => Container(
              color: AppTheme.primary,
              child: const Center(
                child: Text(
                  'Jurnalku',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: Colors.black,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
