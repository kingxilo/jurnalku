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
        duration: _isPressed
            ? widget.duration
            : Duration(milliseconds: (widget.duration.inMilliseconds * 2.1).round()),
        curve: _isPressed ? Curves.easeOutCubic : Curves.easeOutBack,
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
    final resolvedPadding = widget.padding.resolve(Directionality.of(context));
    final innerRadius =
        (widget.borderRadius - resolvedPadding.left).clamp(6.0, 20.0);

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
/// me-morph lebarnya secara elastis (SpringSimulation).
/// - Jika semua kategori muat di lebar tersedia, bar otomatis melebar penuh
///   sejajar edge-to-edge dengan ruang proporsional presisi.
/// - Jika melebihi lebar layar (layar sangat sempit / kategori banyak), otomatis
///   mengaktifkan horizontal scroll lembut + auto-center.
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
    this.chipPadding = const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    this.itemSpacing = 4,
  });

  @override
  State<SmoothCategoryBar> createState() => _SmoothCategoryBarState();
}

class _SmoothCategoryBarState extends State<SmoothCategoryBar>
    with TickerProviderStateMixin {
  late List<GlobalKey> _itemKeys;
  late final AnimationController _leftCtrl;
  late final AnimationController _widthCtrl;

  bool _initialized = false;
  bool _pendingAnimate = false;
  bool _syncScheduled = false;
  bool _queuedAnimate = false;
  bool _isScrollableMode = false;
  double _targetLeft = 0.0;
  double _targetWidth = 0.0;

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
  }

  @override
  void didUpdateWidget(covariant SmoothCategoryBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.categories.length != widget.categories.length) {
      _itemKeys = List.generate(widget.categories.length, (_) => GlobalKey());
      _initialized = false;
      _pendingAnimate = false;
      return;
    }

    if (oldWidget.selectedCategory != widget.selectedCategory) {
      _pendingAnimate = true;
    }
  }

  @override
  void dispose() {
    _leftCtrl.dispose();
    _widthCtrl.dispose();
    super.dispose();
  }

  void _schedulePillSync({required bool animate}) {
    if (animate) _queuedAnimate = true;
    if (_syncScheduled) return;
    _syncScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncScheduled = false;
      final shouldAnimate = _queuedAnimate;
      _queuedAnimate = false;
      if (!mounted || widget.categories.isEmpty) return;

      if (shouldAnimate) {
        const pixelTolerance = Tolerance(distance: 0.2, velocity: 0.4);
        _leftCtrl.animateWith(
          SpringSimulation(
            kSmoothSpring,
            _leftCtrl.value,
            _targetLeft,
            _leftCtrl.velocity,
            tolerance: pixelTolerance,
          ),
        );
        _widthCtrl.animateWith(
          SpringSimulation(
            kSmoothSpring,
            _widthCtrl.value,
            _targetWidth,
            _widthCtrl.velocity,
            tolerance: pixelTolerance,
          ),
        );
        if (_isScrollableMode) {
          _ensureSelectedVisible();
        }
      } else {
        if (_leftCtrl.isAnimating || _widthCtrl.isAnimating) {
          const pixelTolerance = Tolerance(distance: 0.2, velocity: 0.4);
          _leftCtrl.animateWith(
            SpringSimulation(
              kSmoothSpring,
              _leftCtrl.value,
              _targetLeft,
              _leftCtrl.velocity,
              tolerance: pixelTolerance,
            ),
          );
          _widthCtrl.animateWith(
            SpringSimulation(
              kSmoothSpring,
              _widthCtrl.value,
              _targetWidth,
              _widthCtrl.velocity,
              tolerance: pixelTolerance,
            ),
          );
        } else {
          _leftCtrl.value = _targetLeft;
          _widthCtrl.value = _targetWidth;
        }
      }
    });
  }

  void _ensureSelectedVisible() {
    if (!mounted || widget.categories.isEmpty) return;
    final idx = _selectedIndex.clamp(0, _itemKeys.length - 1);
    final ctx = _itemKeys[idx].currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        alignment: 0.5,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  List<double> _measureBoldTextWidths(BuildContext context) {
    final textDirection = Directionality.of(context);
    final textScaler = MediaQuery.textScalerOf(context);
    final baseStyle = DefaultTextStyle.of(context).style;
    final boldStyle = baseStyle.copyWith(
      fontSize: widget.fontSize,
      fontWeight: FontWeight.w800,
      height: 1.15,
    );

    return widget.categories.map((cat) {
      final tp = TextPainter(
        text: TextSpan(text: cat, style: boldStyle),
        textDirection: textDirection,
        textScaler: textScaler,
        maxLines: 1,
      )..layout();
      return tp.width.ceilToDouble();
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.categories.isEmpty) return const SizedBox.shrink();

    final textDirection = Directionality.of(context);
    final resolvedOuter = widget.outerPadding.resolve(textDirection);
    final resolvedChip = widget.chipPadding.resolve(textDirection);
    const double trackPad = 4.0;
    const double borderW = 1.0;
    const double minHorizontalChipPad = 14.0; // min 7px kiri + 7px kanan
    final double outerRadius = widget.height / 2;
    final double innerRadius = (outerRadius - trackPad).clamp(8.0, 24.0);

    return SizedBox(
      height: widget.height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final count = widget.categories.length;
          final textWidths = _measureBoldTextWidths(context);
          final totalText = textWidths.fold<double>(0.0, (s, w) => s + w);
          final totalSpacing = widget.itemSpacing * (count - 1);
          final minRequired =
              totalText + (minHorizontalChipPad * count) + totalSpacing;

          final bool hasFiniteWidth = constraints.maxWidth.isFinite;
          final double availableOuterWidth = hasFiniteWidth
              ? (constraints.maxWidth - resolvedOuter.horizontal)
                  .clamp(0.0, double.infinity)
              : double.infinity;
          final double trackInnerAvailable = hasFiniteWidth
              ? (availableOuterWidth - (trackPad + borderW) * 2)
                  .clamp(0.0, double.infinity)
              : double.infinity;

          final bool fitFullWidth =
              hasFiniteWidth && minRequired <= trackInnerAvailable;
          _isScrollableMode = !fitFullWidth;

          // Hitung lebar & posisi X tiap item secara eksak
          final List<double> itemWidths;
          if (fitFullWidth) {
            final padPerItem =
                (trackInnerAvailable - totalText - totalSpacing) / count;
            itemWidths = textWidths.map((w) => w + padPerItem).toList();
          } else {
            itemWidths = textWidths
                .map((w) => w + resolvedChip.horizontal)
                .toList();
          }

          final List<double> itemLefts = List<double>.filled(count, 0.0);
          double cursor = 0.0;
          for (int i = 0; i < count; i++) {
            itemLefts[i] = cursor;
            cursor += itemWidths[i] + (i == count - 1 ? 0.0 : widget.itemSpacing);
          }

          final selIdx = _selectedIndex.clamp(0, count - 1);
          final newLeft = itemLefts[selIdx];
          final newWidth = itemWidths[selIdx];

          if (!_initialized) {
            _leftCtrl.value = newLeft;
            _widthCtrl.value = newWidth;
            _targetLeft = newLeft;
            _targetWidth = newWidth;
            _initialized = true;
            _pendingAnimate = false;
          } else if (_pendingAnimate ||
              (newLeft - _targetLeft).abs() > 0.2 ||
              (newWidth - _targetWidth).abs() > 0.2) {
            final shouldAnimate = _pendingAnimate;
            _pendingAnimate = false;
            _targetLeft = newLeft;
            _targetWidth = newWidth;
            _schedulePillSync(animate: shouldAnimate);
          }

          final trackContent = Container(
            width: fitFullWidth ? availableOuterWidth : null,
            padding: const EdgeInsets.all(trackPad),
            decoration: BoxDecoration(
              color: AppTheme.bgCard,
              borderRadius: BorderRadius.circular(outerRadius),
              border: Border.all(color: AppTheme.borderColor, width: borderW),
              boxShadow: const [
                BoxShadow(
                  color: Color.fromRGBO(28, 25, 23, 0.03),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                // Morphing spring yellow pill
                AnimatedBuilder(
                  animation: Listenable.merge([_leftCtrl, _widthCtrl]),
                  builder: (context, child) {
                    final maxW = fitFullWidth
                        ? trackInnerAvailable
                        : cursor.clamp(16.0, double.infinity);
                    final w = _widthCtrl.value.clamp(16.0, maxW);
                    final maxLeft = (maxW - w).clamp(0.0, double.infinity);
                    final left = _leftCtrl.value.clamp(0.0, maxLeft);
                    return Positioned(
                      left: left,
                      top: 0,
                      bottom: 0,
                      width: w,
                      child: child!,
                    );
                  },
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: AppTheme.yellowButtonGradient,
                      borderRadius: BorderRadius.circular(innerRadius),
                      border: Border.all(
                        color: AppTheme.yellowDark.withValues(alpha: 0.72),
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

                // Category labels row (lebar eksak agar nol-jitter saat bobot font berubah)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(count, (i) {
                    final cat = widget.categories[i];
                    final isSelected = cat == widget.selectedCategory;
                    return Padding(
                      padding: EdgeInsets.only(
                        right: i == count - 1 ? 0.0 : widget.itemSpacing,
                      ),
                      child: SizedBox(
                        key: _itemKeys[i],
                        width: itemWidths[i],
                        height: double.infinity,
                        child: SmoothPressScale(
                          pressedScale: 0.94,
                          enableHaptic: false,
                          onTap: () {
                            if (!isSelected) {
                              HapticFeedback.selectionClick();
                              widget.onSelected(cat);
                            }
                          },
                          child: Center(
                            child: AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              style: TextStyle(
                                fontSize: widget.fontSize,
                                height: 1.15,
                                fontWeight: isSelected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: isSelected
                                    ? AppTheme.textMain
                                    : AppTheme.textMuted,
                              ),
                              child: Text(
                                cat,
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.fade,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          );

          if (fitFullWidth) {
            return Padding(
              padding: resolvedOuter,
              child: trackContent,
            );
          }

          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: resolvedOuter,
            child: trackContent,
          );
        },
      ),
    );
  }
}

/// Chip filter satuan dengan animasi pegas lembut, transisi warna gradasi halus,
/// animasi ikon masuk/keluar organik (AnimatedSize + AnimatedSwitcher), dan tinggi seragam.
class SmoothFilterChip extends StatefulWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final EdgeInsetsGeometry padding;
  final double fontSize;
  final double minHeight;
  final IconData? icon;

  const SmoothFilterChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    this.fontSize = 12,
    this.minHeight = 38,
    this.icon,
  });

  @override
  State<SmoothFilterChip> createState() => _SmoothFilterChipState();
}

class _SmoothFilterChipState extends State<SmoothFilterChip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _popCtrl;

  static const _popSpring = SpringDescription(
    mass: 1.0,
    stiffness: 340.0,
    damping: 19.0,
  );

  @override
  void initState() {
    super.initState();
    _popCtrl = AnimationController.unbounded(vsync: this, value: 1.0);
  }

  @override
  void didUpdateWidget(covariant SmoothFilterChip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isSelected && widget.isSelected) {
      // Micro-bounce pegas lembut saat chip dipilih agar terasa cair dan hidup
      _popCtrl.animateWith(
        SpringSimulation(
          _popSpring,
          0.95,
          1.0,
          1.8,
          tolerance: const Tolerance(distance: 0.001, velocity: 0.005),
        ),
      );
    }
  }

  @override
  void dispose() {
    _popCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isSelected = widget.isSelected;
    const inactiveGradient = LinearGradient(
      colors: [AppTheme.bgCard, AppTheme.bgCard],
    );

    return SmoothPressScale(
      pressedScale: 0.93,
      duration: const Duration(milliseconds: 95),
      enableHaptic: false,
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      child: AnimatedBuilder(
        animation: _popCtrl,
        builder: (context, child) => Transform.scale(
          scale: _popCtrl.value.clamp(0.90, 1.08),
          child: child,
        ),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          constraints: BoxConstraints(minHeight: widget.minHeight),
          padding: widget.padding,
          decoration: BoxDecoration(
            gradient: isSelected ? AppTheme.yellowButtonGradient : inactiveGradient,
            borderRadius: BorderRadius.circular(widget.minHeight / 2 + 2),
            border: Border.all(
              color: isSelected ? AppTheme.yellowDark : AppTheme.borderColor,
              width: isSelected ? 1.15 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: isSelected
                    ? AppTheme.primary.withValues(alpha: 0.30)
                    : const Color.fromRGBO(28, 25, 23, 0.0),
                blurRadius: isSelected ? 8 : 0,
                offset: isSelected ? const Offset(0, 2) : Offset.zero,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              AnimatedSize(
                duration: const Duration(milliseconds: 230),
                curve: Curves.easeOutCubic,
                alignment: Alignment.centerLeft,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 210),
                  switchInCurve: Curves.easeOutBack,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.65, end: 1.0).animate(anim),
                      child: child,
                    ),
                  ),
                  child: widget.icon != null
                      ? Padding(
                          key: ValueKey(widget.icon),
                          padding: const EdgeInsets.only(right: 5),
                          child: Icon(
                            widget.icon,
                            size: widget.fontSize + 2.5,
                            color: isSelected
                                ? AppTheme.textMain
                                : AppTheme.textMuted,
                          ),
                        )
                      : const SizedBox.shrink(key: ValueKey('no-icon')),
                ),
              ),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                style: TextStyle(
                  fontSize: widget.fontSize,
                  height: 1.15,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected ? AppTheme.textMain : AppTheme.textMuted,
                ),
                child: Text(
                  widget.label,
                  maxLines: 1,
                  softWrap: false,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
