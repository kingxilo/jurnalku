import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

/// Fisika pegas standar aplikasi: responsif, elastis lembut, dan tidak kaku.
const SpringDescription kSmoothSpring = SpringDescription(
  mass: 1.0,
  stiffness: 280.0,
  damping: 22.0,
);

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

/// Kontrol segmen dengan indikator pil kuning berbasis fisika pegas (SpringSimulation)
/// dan subtle liquid stretch sehingga gerakan terasa cair, elastis, dan bisa di-interrupt mulus.
class SmoothSegmentedControl<T> extends StatefulWidget {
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
  State<SmoothSegmentedControl<T>> createState() =>
      _SmoothSegmentedControlState<T>();
}

class _SmoothSegmentedControlState<T> extends State<SmoothSegmentedControl<T>>
    with SingleTickerProviderStateMixin {
  late final AnimationController _posCtrl;

  int get _activeIndex {
    if (widget.options.isEmpty) return 0;
    final idx =
        widget.options.indexWhere((o) => o.value == widget.selectedValue);
    return idx == -1 ? 0 : idx;
  }

  @override
  void initState() {
    super.initState();
    _posCtrl = AnimationController.unbounded(
      vsync: this,
      value: _activeIndex.toDouble(),
    );
  }

  @override
  void didUpdateWidget(covariant SmoothSegmentedControl<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.options.isEmpty) return;
    final target = _activeIndex.toDouble();
    if ((target - _posCtrl.value).abs() > 0.001 ||
        oldWidget.selectedValue != widget.selectedValue) {
      final sim = SpringSimulation(
        kSmoothSpring,
        _posCtrl.value,
        target,
        _posCtrl.velocity,
        tolerance: const Tolerance(distance: 0.001, velocity: 0.001),
      );
      _posCtrl.animateWith(sim);
    }
  }

  @override
  void dispose() {
    _posCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.options.isEmpty) return const SizedBox.shrink();
    final innerRadius = (widget.borderRadius - 3).clamp(6.0, 20.0);

    return Container(
      padding: widget.padding,
      decoration: BoxDecoration(
        color: widget.backgroundColor ?? AppTheme.bgCard,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        border: Border.all(color: AppTheme.borderColor),
        boxShadow: widget.containerShadow ?? const [
          BoxShadow(
            color: Color.fromRGBO(28, 25, 23, 0.03),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: SizedBox(
        height: widget.height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final count = widget.options.length;
            final itemWidth = constraints.maxWidth / count;

            return Stack(
              children: [
                AnimatedBuilder(
                  animation: _posCtrl,
                  builder: (context, child) {
                    final pos = _posCtrl.value;
                    // Subtle liquid stretch proporsional terhadap kecepatan gerak pil
                    final stretch =
                        (_posCtrl.velocity.abs() * 0.014).clamp(0.0, 0.10);
                    final pillWidth = (itemWidth * (1.0 + stretch))
                        .clamp(itemWidth, constraints.maxWidth);
                    final centerX = (pos + 0.5) * itemWidth;
                    final left = (centerX - (pillWidth / 2))
                        .clamp(0.0, (constraints.maxWidth - pillWidth).clamp(0.0, double.infinity));

                    return Positioned(
                      left: left,
                      top: 0,
                      bottom: 0,
                      width: pillWidth,
                      child: child!,
                    );
                  },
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
                          color: AppTheme.primary.withValues(alpha: 0.22),
                          blurRadius: 5,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: widget.options.map((opt) {
                    final isSelected = opt.value == widget.selectedValue;
                    return Expanded(
                      child: SmoothPressScale(
                        pressedScale: 0.94,
                        enableHaptic: false,
                        onTap: () {
                          if (!isSelected) {
                            HapticFeedback.selectionClick();
                            widget.onChanged(opt.value);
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
                                    size: widget.fontSize + 2,
                                    color: isSelected
                                        ? AppTheme.textMain
                                        : AppTheme.textMuted,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Flexible(
                                  child: AnimatedDefaultTextStyle(
                                    duration: const Duration(milliseconds: 220),
                                    curve: Curves.easeOutCubic,
                                    style: TextStyle(
                                      fontSize: widget.fontSize,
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

/// Bar pilihan kategori horizontal dengan pil kuning tunggal yang meluncur dan
/// me-morph lebarnya secara elastis (SpringSimulation) mengikuti lebar teks tiap
/// kategori + auto-scroll lembut menengahkan pilihan di layar HP.
class SmoothCategoryBar extends StatefulWidget {
  final List<String> categories;
  final String selectedCategory;
  final ValueChanged<String> onSelected;
  final EdgeInsetsGeometry outerPadding;
  final double height;
  final double fontSize;
  final EdgeInsetsGeometry chipPadding;
  final double itemSpacing;

  const SmoothCategoryBar({
    super.key,
    required this.categories,
    required this.selectedCategory,
    required this.onSelected,
    this.outerPadding = const EdgeInsets.symmetric(horizontal: 20),
    this.height = 42,
    this.fontSize = 12,
    this.chipPadding = const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
    this.itemSpacing = 4,
  });

  @override
  State<SmoothCategoryBar> createState() => _SmoothCategoryBarState();
}

class _SmoothCategoryBarState extends State<SmoothCategoryBar>
    with TickerProviderStateMixin {
  final GlobalKey _stackKey = GlobalKey();
  late List<GlobalKey> _itemKeys;
  late final AnimationController _leftCtrl;
  late final AnimationController _widthCtrl;
  bool _hasMeasured = false;

  int get _selectedIndex {
    final idx = widget.categories.indexOf(widget.selectedCategory);
    return idx == -1 ? 0 : idx;
  }

  @override
  void initState() {
    super.initState();
    _itemKeys = List.generate(widget.categories.length, (_) => GlobalKey());
    _leftCtrl = AnimationController.unbounded(vsync: this, value: 0.0);
    _widthCtrl = AnimationController.unbounded(vsync: this, value: 0.0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncPillToSelected(animate: false);
    });
  }

  @override
  void didUpdateWidget(covariant SmoothCategoryBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.categories.length != widget.categories.length) {
      _itemKeys = List.generate(widget.categories.length, (_) => GlobalKey());
      _hasMeasured = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _syncPillToSelected(animate: false);
      });
      return;
    }

    if (oldWidget.selectedCategory != widget.selectedCategory) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _syncPillToSelected(animate: true);
        _ensureSelectedVisible();
      });
    }
  }

  @override
  void dispose() {
    _leftCtrl.dispose();
    _widthCtrl.dispose();
    super.dispose();
  }

  void _syncPillToSelected({required bool animate}) {
    if (!mounted || widget.categories.isEmpty) return;
    final idx = _selectedIndex.clamp(0, _itemKeys.length - 1);
    final stackBox =
        _stackKey.currentContext?.findRenderObject() as RenderBox?;
    final itemBox =
        _itemKeys[idx].currentContext?.findRenderObject() as RenderBox?;

    if (stackBox == null || itemBox == null || !stackBox.hasSize || !itemBox.hasSize) {
      return;
    }

    final offset = itemBox.localToGlobal(Offset.zero, ancestor: stackBox);
    final targetLeft = offset.dx;
    final targetWidth = itemBox.size.width;

    if (!animate || !_hasMeasured) {
      _leftCtrl.value = targetLeft;
      _widthCtrl.value = targetWidth;
      if (!_hasMeasured) {
        setState(() => _hasMeasured = true);
      }
      return;
    }

    const pixelTolerance = Tolerance(distance: 0.25, velocity: 0.5);
    _leftCtrl.animateWith(
      SpringSimulation(
        kSmoothSpring,
        _leftCtrl.value,
        targetLeft,
        _leftCtrl.velocity,
        tolerance: pixelTolerance,
      ),
    );
    _widthCtrl.animateWith(
      SpringSimulation(
        kSmoothSpring,
        _widthCtrl.value,
        targetWidth,
        _widthCtrl.velocity,
        tolerance: pixelTolerance,
      ),
    );
  }

  void _ensureSelectedVisible() {
    if (!mounted || widget.categories.isEmpty) return;
    final idx = _selectedIndex.clamp(0, _itemKeys.length - 1);
    final ctx = _itemKeys[idx].currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        alignment: 0.5,
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.categories.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: widget.height,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: widget.outerPadding,
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppTheme.bgCard,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppTheme.borderColor),
            boxShadow: const [
              BoxShadow(
                color: Color.fromRGBO(0, 0, 0, 0.03),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Stack(
            key: _stackKey,
            alignment: Alignment.centerLeft,
            children: [
              // Morphing spring yellow pill
              if (_hasMeasured)
                AnimatedBuilder(
                  animation: Listenable.merge([_leftCtrl, _widthCtrl]),
                  builder: (context, child) {
                    final w = _widthCtrl.value.clamp(16.0, 400.0);
                    return Positioned(
                      left: _leftCtrl.value,
                      top: 0,
                      bottom: 0,
                      width: w,
                      child: child!,
                    );
                  },
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: AppTheme.yellowButtonGradient,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppTheme.yellowDark.withValues(alpha: 0.75),
                        width: 0.8,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primary.withValues(alpha: 0.22),
                          blurRadius: 5,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                ),

              // Category labels row
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(widget.categories.length, (i) {
                  final cat = widget.categories[i];
                  final isSelected = cat == widget.selectedCategory;
                  return Padding(
                    padding: EdgeInsets.only(
                      right: i == widget.categories.length - 1
                          ? 0
                          : widget.itemSpacing,
                    ),
                    child: SmoothPressScale(
                      key: _itemKeys[i],
                      pressedScale: 0.93,
                      enableHaptic: false,
                      onTap: () {
                        if (!isSelected) {
                          HapticFeedback.selectionClick();
                          widget.onSelected(cat);
                        }
                      },
                      child: Container(
                        padding: widget.chipPadding,
                        decoration: (!_hasMeasured && isSelected)
                            ? BoxDecoration(
                                gradient: AppTheme.yellowButtonGradient,
                                borderRadius: BorderRadius.circular(18),
                              )
                            : null,
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            style: TextStyle(
                              fontSize: widget.fontSize,
                              fontWeight: isSelected
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: isSelected
                                  ? AppTheme.textMain
                                  : AppTheme.textMuted,
                            ),
                            child: Text(cat),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Chip filter satuan dengan animasi warna, shadow, efek tekan lembut, dan haptic feedback.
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
