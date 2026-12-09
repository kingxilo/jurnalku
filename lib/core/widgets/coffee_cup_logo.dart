import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Minimalist Vector Takeaway Coffee Cup Logo
/// Desain modern, clean, dan profesional — takeaway paper cup dengan lid & kraft sleeve.
class CoffeeCupLogo extends StatelessWidget {
  final double size;
  final Color? color;
  final Color? sleeveColor;
  final bool isOutlined;

  const CoffeeCupLogo({
    super.key,
    this.size = 40,
    this.color,
    this.sleeveColor,
    this.isOutlined = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _TakeawayCupPainter(
          color: color ?? AppTheme.primary,
          sleeveColor: sleeveColor,
          isOutlined: isOutlined,
        ),
      ),
    );
  }
}

class _TakeawayCupPainter extends CustomPainter {
  final Color color;
  final Color? sleeveColor;
  final bool isOutlined;

  _TakeawayCupPainter({
    required this.color,
    this.sleeveColor,
    this.isOutlined = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    if (isOutlined) {
      final strokeW = (w * 0.08).clamp(1.4, 2.4);
      final strokePaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      // 1. Lid Upper Cap (Outlined)
      final lidCap = RRect.fromRectAndRadius(
        Rect.fromLTRB(w * 0.30, h * 0.10, w * 0.70, h * 0.20),
        Radius.circular(w * 0.04),
      );
      canvas.drawRRect(lidCap, strokePaint);

      // 2. Lid Rim (Outlined)
      final lidRim = RRect.fromRectAndRadius(
        Rect.fromLTRB(w * 0.18, h * 0.19, w * 0.82, h * 0.27),
        Radius.circular(w * 0.03),
      );
      canvas.drawRRect(lidRim, strokePaint);

      // 3. Tapered Cup Body (Outlined)
      final cupPath = Path();
      cupPath.moveTo(w * 0.24, h * 0.28);
      cupPath.lineTo(w * 0.76, h * 0.28);
      cupPath.lineTo(w * 0.69, h * 0.87);
      cupPath.quadraticBezierTo(w * 0.50, h * 0.90, w * 0.31, h * 0.87);
      cupPath.close();
      canvas.drawPath(cupPath, strokePaint);

      // 4. Center Minimalist Sleeve Line
      final sleevePaint = Paint()
        ..color = sleeveColor ?? color
        ..style = PaintingStyle.stroke
        ..strokeWidth = (strokeW * 0.9).clamp(1.2, 2.0)
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(
        Offset(w * 0.35, h * 0.56),
        Offset(w * 0.65, h * 0.56),
        sleevePaint,
      );
    } else {
      final fillPaint = Paint()
        ..color = color
        ..style = PaintingStyle.fill;

      // 1. Lid Upper Cap (Filled)
      final lidCap = RRect.fromRectAndRadius(
        Rect.fromLTRB(w * 0.28, h * 0.10, w * 0.72, h * 0.20),
        Radius.circular(w * 0.035),
      );
      canvas.drawRRect(lidCap, fillPaint);

      // 2. Lid Rim (Filled)
      final lidRim = RRect.fromRectAndRadius(
        Rect.fromLTRB(w * 0.18, h * 0.19, w * 0.82, h * 0.27),
        Radius.circular(w * 0.03),
      );
      canvas.drawRRect(lidRim, fillPaint);

      // 3. Tapered Cup Body (Filled)
      final cupPath = Path();
      cupPath.moveTo(w * 0.23, h * 0.28);
      cupPath.lineTo(w * 0.77, h * 0.28);
      cupPath.lineTo(w * 0.70, h * 0.88);
      cupPath.quadraticBezierTo(w * 0.50, h * 0.91, w * 0.30, h * 0.88);
      cupPath.close();
      canvas.drawPath(cupPath, fillPaint);

      // 4. Minimalist Kraft Sleeve Line with smart contrast
      final effectiveSleeveColor = sleeveColor ??
          (color == AppTheme.primary
              ? AppTheme.textMain
              : (color == AppTheme.textMain || color == AppTheme.black
                  ? AppTheme.primary
                  : Colors.white));

      final accentPaint = Paint()
        ..color = effectiveSleeveColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = (w * 0.06).clamp(1.5, 3.2)
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(
        Offset(w * 0.34, h * 0.56),
        Offset(w * 0.66, h * 0.56),
        accentPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TakeawayCupPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.sleeveColor != sleeveColor ||
      oldDelegate.isOutlined != isOutlined;
}

/// Container Badge Pembungkus Logo App / Jurnalku
class CoffeeCupBadge extends StatelessWidget {
  final double size;
  final double cupSize;
  final Color? backgroundColor;
  final Color? cupColor;
  final Color? sleeveColor;

  const CoffeeCupBadge({
    super.key,
    this.size = 64,
    this.cupSize = 36,
    this.backgroundColor,
    this.cupColor,
    this.sleeveColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor ?? AppTheme.primary,
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.28),
        child: Image.asset(
          'assets/images/jurnalku.jpeg',
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Image.asset(
            'assets/jurnalku.jpeg',
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Center(
              child: CoffeeCupLogo(
                size: cupSize,
                color: cupColor ?? AppTheme.textMain,
                sleeveColor: sleeveColor ?? Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
