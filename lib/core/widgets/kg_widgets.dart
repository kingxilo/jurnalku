import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';
export 'coffee_cup_logo.dart';
export 'app_logo.dart';
export 'smooth_controls.dart';

class KGCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final Gradient? gradient;
  final double? elevation;
  final BorderRadius? borderRadius;
  final Color? color;
  final Border? border;

  const KGCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.gradient,
    this.elevation,
    this.borderRadius,
    this.color,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(18);
    final resolvedPadding = padding ?? const EdgeInsets.all(16);

    final decoration = BoxDecoration(
      color: gradient == null ? (color ?? AppTheme.bgCard) : null,
      gradient: gradient,
      borderRadius: radius,
      border: border ?? Border.all(color: AppTheme.borderColor),
      boxShadow: AppTheme.cardShadow,
    );

    if (onTap == null) {
      return Container(
        decoration: decoration,
        padding: resolvedPadding,
        child: child,
      );
    }

    return _InteractiveKGCard(
      onTap: onTap!,
      radius: radius,
      decoration: decoration,
      padding: resolvedPadding,
      child: child,
    );
  }
}

class _InteractiveKGCard extends StatefulWidget {
  final VoidCallback onTap;
  final BorderRadius radius;
  final BoxDecoration decoration;
  final EdgeInsetsGeometry padding;
  final Widget child;

  const _InteractiveKGCard({
    required this.onTap,
    required this.radius,
    required this.decoration,
    required this.padding,
    required this.child,
  });

  @override
  State<_InteractiveKGCard> createState() => _InteractiveKGCardState();
}

class _InteractiveKGCardState extends State<_InteractiveKGCard> {
  bool _isPressed = false;

  void _setPressed(bool v) {
    if (_isPressed != v) setState(() => _isPressed = v);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _isPressed ? 0.985 : 1.0,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOut,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: widget.radius,
          boxShadow: widget.decoration.boxShadow,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: widget.radius,
          child: Ink(
            decoration: widget.decoration.copyWith(boxShadow: const []),
            child: InkWell(
              onTapDown: (_) => _setPressed(true),
              onTapCancel: () => _setPressed(false),
              onTap: () {
                _setPressed(false);
                HapticFeedback.lightImpact();
                widget.onTap();
              },
              borderRadius: widget.radius,
              splashColor: AppTheme.primary.withValues(alpha: 0.22),
              highlightColor: AppTheme.primary.withValues(alpha: 0.10),
              child: Padding(
                padding: widget.padding,
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Clean Flat Primary Button ───────────────────────────────────────────────
class KGPrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final double? width;
  final double height;
  final Color? backgroundColor;
  final Color? textColor;

  const KGPrimaryButton({
    super.key,
    required this.text,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.width,
    this.height = 48,
    this.backgroundColor,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final isEnabled = onPressed != null && !isLoading;
    final bg = isEnabled
        ? (backgroundColor ?? AppTheme.primary)
        : AppTheme.borderColor;
    final fg = isEnabled
        ? (textColor ?? AppTheme.textMain)
        : AppTheme.textDim;

    return _InteractivePrimaryButton(
      width: width,
      height: height,
      bg: bg,
      fg: fg,
      isEnabled: isEnabled,
      isLoading: isLoading,
      text: text,
      icon: icon,
      onPressed: onPressed,
    );
  }
}

class _InteractivePrimaryButton extends StatefulWidget {
  final double? width;
  final double height;
  final Color bg;
  final Color fg;
  final bool isEnabled;
  final bool isLoading;
  final String text;
  final IconData? icon;
  final VoidCallback? onPressed;

  const _InteractivePrimaryButton({
    required this.width,
    required this.height,
    required this.bg,
    required this.fg,
    required this.isEnabled,
    required this.isLoading,
    required this.text,
    required this.icon,
    required this.onPressed,
  });

  @override
  State<_InteractivePrimaryButton> createState() =>
      _InteractivePrimaryButtonState();
}

class _InteractivePrimaryButtonState extends State<_InteractivePrimaryButton> {
  bool _isPressed = false;

  void _setPressed(bool v) {
    if (_isPressed != v) setState(() => _isPressed = v);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: (widget.isEnabled && _isPressed) ? 0.97 : 1.0,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOut,
      child: Listener(
        onPointerDown: widget.isEnabled ? (_) => _setPressed(true) : null,
        onPointerUp: (_) => _setPressed(false),
        onPointerCancel: (_) => _setPressed(false),
        child: SizedBox(
          width: widget.width ?? double.infinity,
          height: widget.height,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: widget.bg,
              foregroundColor: widget.fg,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            onPressed: widget.isLoading || widget.onPressed == null
                ? null
                : () {
                    HapticFeedback.lightImpact();
                    widget.onPressed?.call();
                  },
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: widget.isLoading
                  ? const SizedBox(
                      key: ValueKey('loading'),
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppTheme.textMain,
                      ),
                    )
                  : Row(
                      key: ValueKey('label-${widget.text}'),
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (widget.icon != null) ...[
                          Icon(widget.icon, size: 18, color: widget.fg),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          widget.text,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: widget.fg,
                            letterSpacing: 0.1,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Status Badge ─────────────────────────────────────────────────────────────
class KGBadge extends StatelessWidget {
  final String label;
  final Color color;
  final Color bgColor;
  final IconData? icon;

  const KGBadge({
    super.key,
    required this.label,
    required this.color,
    required this.bgColor,
    this.icon,
  });

  factory KGBadge.success(String label, {IconData? icon}) => KGBadge(
        label: label,
        color: AppTheme.success,
        bgColor: AppTheme.successBg,
        icon: icon,
      );

  factory KGBadge.danger(String label, {IconData? icon}) => KGBadge(
        label: label,
        color: AppTheme.danger,
        bgColor: AppTheme.dangerBg,
        icon: icon,
      );

  factory KGBadge.warning(String label, {IconData? icon}) => KGBadge(
        label: label,
        color: AppTheme.warning,
        bgColor: AppTheme.warningBg,
        icon: icon,
      );

  factory KGBadge.info(String label, {IconData? icon}) => KGBadge(
        label: label,
        color: AppTheme.info,
        bgColor: AppTheme.infoBg,
        icon: icon,
      );

  factory KGBadge.primary(String label, {IconData? icon}) => KGBadge(
        label: label,
        color: AppTheme.textAccent,
        bgColor: AppTheme.primaryContainer,
        icon: icon,
      );

  factory KGBadge.category(String label, {IconData? icon}) => KGBadge(
        label: label,
        color: const Color(0xFF475569),
        bgColor: const Color(0xFFF1F5F9),
        icon: icon,
      );

  factory KGBadge.neutral(String label, {IconData? icon}) => KGBadge(
        label: label,
        color: const Color(0xFF475569),
        bgColor: const Color(0xFFF1F5F9),
        icon: icon,
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Stat Card Widget ─────────────────────────────────────────────────────────
class KGStatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData? icon;
  final Widget? customIcon;
  final Color iconColor;
  final Color iconBg;
  final String? subtitle;

  const KGStatCard({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.customIcon,
    this.iconColor = const Color(0xFF8B5CF6),
    this.iconBg = const Color(0xFFEDE9FE),
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return KGCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: iconColor.withValues(alpha: 0.16),
              ),
            ),
            child: customIcon ??
                Icon(icon ?? Icons.analytics_outlined,
                    color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.18),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: Text(
                      value,
                      key: ValueKey<String>(value),
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textMain,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 1),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppTheme.textDim,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Section Header ───────────────────────────────────────────────────────────
class KGSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const KGSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 4,
                height: 19,
                margin: const EdgeInsets.only(top: 2, right: 9),
                decoration: BoxDecoration(
                  gradient: AppTheme.yellowButtonGradient,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: AppTheme.yellowDark.withValues(alpha: 0.6),
                    width: 0.5,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textMain,
                        letterSpacing: -0.25,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing!,
        ],
      ],
    );
  }
}

// ─── Empty State ──────────────────────────────────────────────────────────────
class KGEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  const KGEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppTheme.bgCardElevated,
                shape: BoxShape.circle,
                border: Border.all(color: AppTheme.borderColor),
              ),
              child: Icon(icon, color: AppTheme.textMuted, size: 26),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppTheme.textMain,
              ),
              textAlign: TextAlign.center,
            ),
            if (message != null) ...[
              const SizedBox(height: 6),
              Text(
                message!,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textMuted,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: 18),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Loading Shimmer placeholder ─────────────────────────────────────────────
class KGShimmerBox extends StatelessWidget {
  final double width;
  final double height;
  final double borderRadius;

  const KGShimmerBox({
    super.key,
    this.width = double.infinity,
    this.height = 16,
    this.borderRadius = 8,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppTheme.bgCardElevated,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

// ─── Luminous Yellow-to-Cream Brand Hero Card ────────────────────────────────
class KGBrandHeroCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  const KGBrandHeroCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.borderRadius = 20,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.heroYellowCreamGradient,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: AppTheme.heroYellowBorder,
          width: 1.2,
        ),
        boxShadow: AppTheme.heroShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius - 1),
        child: Stack(
          children: [
            Positioned(
              top: -36,
              right: -28,
              child: Container(
                width: 132,
                height: 132,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.36),
                ),
              ),
            ),
            Positioned(
              bottom: -44,
              right: 48,
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.24),
                ),
              ),
            ),
            Padding(
              padding: padding,
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Visual Horizontal Stock Level Progress Bar ──────────────────────────────
class KGStockLevelBar extends StatelessWidget {
  final int qty;
  final int maxReference;
  final int lowThreshold;

  const KGStockLevelBar({
    super.key,
    required this.qty,
    this.maxReference = 100,
    this.lowThreshold = 20,
  });

  @override
  Widget build(BuildContext context) {
    final safeMax = maxReference <= 0 ? 100 : maxReference;
    final ratio = (qty / safeMax).clamp(0.0, 1.0);
    final Color barColor = qty <= 0
        ? AppTheme.danger
        : (qty < lowThreshold
            ? (qty < 10 ? AppTheme.danger : AppTheme.warning)
            : AppTheme.success);

    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Container(
        height: 7,
        width: double.infinity,
        color: AppTheme.bgCardElevated,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: qty > 0 ? ratio.clamp(0.05, 1.0) : 0.0),
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeOutCubic,
          builder: (context, value, _) {
            return FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: value,
              child: Container(
                decoration: BoxDecoration(
                  color: barColor,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// ─── Shared Dialog / Sheet Controller Dispose Scope ──────────────────────────
class DisposeScope extends StatefulWidget {
  final VoidCallback onDispose;
  final Widget child;

  const DisposeScope({
    super.key,
    required this.onDispose,
    required this.child,
  });

  @override
  State<DisposeScope> createState() => _DisposeScopeState();
}

class _DisposeScopeState extends State<DisposeScope> {
  @override
  void dispose() {
    widget.onDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

// ─── Shared Logout Confirmation Dialog ───────────────────────────────────────
Future<bool> showLogoutConfirmDialog(
  BuildContext context, {
  required String message,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppTheme.bgCard,
      title: const Text(
        'Keluar?',
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
      ),
      content: Text(
        message,
        style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Batal', style: TextStyle(color: AppTheme.textMuted)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.danger,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Ya, Keluar'),
        ),
      ],
    ),
  );
  return confirmed == true;
}
