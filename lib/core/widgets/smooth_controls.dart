import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

/// Membungkus widget apa pun agar memiliki efek tekan kenyal (scale-down halus)
/// serta opsional haptic feedback tanpa mengubah tata letak.
class SmoothPressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final Duration duration;
  final bool enableHaptic;
  final HitTestBehavior behavior;

  const SmoothPressScale({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.96,
    this.duration = const Duration(milliseconds: 110),
    this.enableHaptic = true,
    this.behavior = HitTestBehavior.opaque,
  });

  @override
  State<SmoothPressScale> createState() => _SmoothPressScaleState();
}

class _SmoothPressScaleState extends State<SmoothPressScale> {
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (_isPressed != value) {
      setState(() => _isPressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return GestureDetector(
      behavior: widget.behavior,
      onTapDown: enabled ? (_) => _setPressed(true) : null,
      onTapUp: enabled ? (_) => _setPressed(false) : null,
      onTapCancel: enabled ? () => _setPressed(false) : null,
      onTap: enabled
          ? () {
              if (widget.enableHaptic) {
                HapticFeedback.lightImpact();
              }
              widget.onTap?.call();
            }
          : null,
      child: AnimatedScale(
        scale: (enabled && _isPressed) ? widget.pressedScale : 1.0,
        duration: widget.duration,
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

class SmoothSegmentOption<T> {
  final T value;
  final String label;
  final IconData? icon;

  const SmoothSegmentOption({
    required this.value,
    required this.label,
    this.icon,
  });
}

/// Kontrol segmen dengan indikator pil kuning yang meluncur mulus saat berpindah opsi.
class SmoothSegmentedControl<T> extends StatelessWidget {
  final List<SmoothSegmentOption<T>> options;
  final T selectedValue;
  final ValueChanged<T> onChanged;
  final double height;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final double fontSize;
  final List<BoxShadow>? containerShadow;

  const SmoothSegmentedControl({
    super.key,
    required this.options,
    required this.selectedValue,
    required this.onChanged,
    this.height = 40,
    this.borderRadius = 12,
    this.padding = const EdgeInsets.all(4),
    this.backgroundColor,
    this.fontSize = 12,
    this.containerShadow,
  });

  @override
  Widget build(BuildContext context) {
    if (options.isEmpty) return const SizedBox.shrink();
    final rawIndex = options.indexWhere((o) => o.value == selectedValue);
    final activeIndex = rawIndex == -1 ? 0 : rawIndex;
    final innerRadius = (borderRadius - 3).clamp(6.0, 20.0);

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? AppTheme.bgCard,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: AppTheme.borderColor),
        boxShadow: containerShadow,
      ),
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final itemWidth = constraints.maxWidth / options.length;
            return Stack(
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  left: activeIndex * itemWidth,
                  top: 0,
                  bottom: 0,
                  width: itemWidth,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: AppTheme.yellowButtonGradient,
                      borderRadius: BorderRadius.circular(innerRadius),
                      border: Border.all(
                        color: AppTheme.yellowDark.withValues(alpha: 0.7),
                        width: 0.8,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primary.withValues(alpha: 0.30),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: options.map((opt) {
                    final isSelected = opt.value == selectedValue;
                    return Expanded(
                      child: SmoothPressScale(
                        pressedScale: 0.94,
                        enableHaptic: false,
                        onTap: () {
                          if (!isSelected) {
                            HapticFeedback.selectionClick();
                            onChanged(opt.value);
                          }
                        },
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (opt.icon != null) ...[
                                  Icon(
                                    opt.icon,
                                    size: fontSize + 2,
                                    color: isSelected
                                        ? AppTheme.textMain
                                        : AppTheme.textMuted,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Flexible(
                                  child: AnimatedDefaultTextStyle(
                                    duration: const Duration(milliseconds: 200),
                                    curve: Curves.easeOutCubic,
                                    style: TextStyle(
                                      fontSize: fontSize,
                                      fontWeight: isSelected
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      color: isSelected
                                          ? AppTheme.textMain
                                          : AppTheme.textMuted,
                                    ),
                                    child: Text(
                                      opt.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Chip filter kategori / metode pembayaran dengan animasi warna, shadow,
/// efek tekan lembut, dan haptic feedback.
class SmoothFilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final EdgeInsetsGeometry padding;
  final double fontSize;
  final IconData? icon;

  const SmoothFilterChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
    this.fontSize = 12,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return SmoothPressScale(
      pressedScale: 0.93,
      enableHaptic: false,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: padding,
        decoration: BoxDecoration(
          gradient: isSelected ? AppTheme.yellowButtonGradient : null,
          color: isSelected ? null : AppTheme.bgCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppTheme.yellowDark : AppTheme.borderColor,
            width: isSelected ? 1.1 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppTheme.primary.withValues(alpha: 0.30),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: fontSize + 2,
                color: isSelected ? AppTheme.textMain : AppTheme.textMuted,
              ),
              const SizedBox(width: 5),
            ],
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? AppTheme.textMain : AppTheme.textMuted,
              ),
              child: Text(label),
            ),
          ],
        ),
      ),
    );
  }
}
