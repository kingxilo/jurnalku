import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import 'smooth_controls.dart';

class SmoothNavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const SmoothNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

/// Bottom Navigation Bar dengan indikator pil kuning berbasis SpringSimulation
/// (meluncur elastis + subtle liquid stretch), respons tekan, animasi ikon, dan haptic.
class SmoothBottomNavBar extends StatefulWidget {
  final List<SmoothNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  const SmoothBottomNavBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  @override
  State<SmoothBottomNavBar> createState() => _SmoothBottomNavBarState();
}

class _SmoothBottomNavBarState extends State<SmoothBottomNavBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _posCtrl;

  int get _safeIndex =>
      widget.items.isEmpty ? 0 : widget.selectedIndex.clamp(0, widget.items.length - 1);

  @override
  void initState() {
    super.initState();
    _posCtrl = AnimationController.unbounded(
      vsync: this,
      value: _safeIndex.toDouble(),
    );
  }

  @override
  void didUpdateWidget(covariant SmoothBottomNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.items.isEmpty) return;
    final target = _safeIndex.toDouble();
    if (oldWidget.selectedIndex != widget.selectedIndex ||
        (target - _posCtrl.value).abs() > 0.001) {
      _posCtrl.animateWith(
        SpringSimulation(
          kSmoothSpring,
          _posCtrl.value,
          target,
          _posCtrl.velocity,
          tolerance: const Tolerance(distance: 0.001, velocity: 0.001),
        ),
      );
    }
  }

  @override
  void dispose() {
    _posCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final safeIndex = _safeIndex;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        border: Border(top: BorderSide(color: AppTheme.borderColor)),
        boxShadow: [
          BoxShadow(
            color: Color.fromRGBO(28, 25, 23, 0.07),
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: SizedBox(
            height: 58,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final itemWidth = constraints.maxWidth / widget.items.length;
                const horizontalInset = 3.0;
                final basePillWidth =
                    (itemWidth - (horizontalInset * 2)).clamp(24.0, 180.0);

                return Stack(
                  children: [
                    // Spring-driven sliding yellow pill indicator with liquid stretch
                    AnimatedBuilder(
                      animation: _posCtrl,
                      builder: (context, child) {
                        final pos = _posCtrl.value;
                        final stretch =
                            (_posCtrl.velocity.abs() * 0.014).clamp(0.0, 0.10);
                        final pillWidth = (basePillWidth * (1.0 + stretch))
                            .clamp(basePillWidth, constraints.maxWidth);
                        final centerX = (pos + 0.5) * itemWidth;
                        final left = (centerX - (pillWidth / 2)).clamp(
                          horizontalInset,
                          (constraints.maxWidth - pillWidth - horizontalInset)
                              .clamp(horizontalInset, double.infinity),
                        );

                        return Positioned(
                          left: left,
                          top: 1,
                          bottom: 1,
                          width: pillWidth,
                          child: child!,
                        );
                      },
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: AppTheme.yellowButtonGradient,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primary.withValues(alpha: 0.35),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Interactive navigation items
                    Row(
                      children: List.generate(widget.items.length, (index) {
                        return Expanded(
                          child: _SmoothNavBarButton(
                            item: widget.items[index],
                            isSelected: index == safeIndex,
                            onTap: () {
                              if (index != safeIndex) {
                                HapticFeedback.selectionClick();
                                widget.onDestinationSelected(index);
                              } else {
                                HapticFeedback.lightImpact();
                              }
                            },
                          ),
                        );
                      }),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _SmoothNavBarButton extends StatefulWidget {
  final SmoothNavItem item;
  final bool isSelected;
  final VoidCallback onTap;

  const _SmoothNavBarButton({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_SmoothNavBarButton> createState() => _SmoothNavBarButtonState();
}

class _SmoothNavBarButtonState extends State<_SmoothNavBarButton> {
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (_isPressed != value) {
      setState(() => _isPressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSelected = widget.isSelected;

    return Semantics(
      button: true,
      selected: isSelected,
      label: widget.item.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _isPressed ? 0.90 : 1.0,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedScale(
                  scale: isSelected ? 1.1 : 1.0,
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutBack,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 0.85, end: 1.0)
                            .animate(animation),
                        child: child,
                      ),
                    ),
                    child: Icon(
                      isSelected ? widget.item.activeIcon : widget.item.icon,
                      key: ValueKey<bool>(isSelected),
                      size: 22,
                      color: isSelected ? AppTheme.textMain : AppTheme.textDim,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.1,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                    color: isSelected ? AppTheme.textMain : AppTheme.textDim,
                  ),
                  child: Text(
                    widget.item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Wrapper tab berbasis IndexedStack agar seluruh state halaman tetap terjaga,
/// namun perpindahan antar tab terasa mulus dengan transisi fade + subtle slide.
class SmoothTabView extends StatefulWidget {
  final int currentIndex;
  final List<Widget> children;
  final Duration duration;

  const SmoothTabView({
    super.key,
    required this.currentIndex,
    required this.children,
    this.duration = const Duration(milliseconds: 220),
  });

  @override
  State<SmoothTabView> createState() => _SmoothTabViewState();
}

class _SmoothTabViewState extends State<SmoothTabView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: 1.0,
    );
    _configureAnimations(direction: 0.0);
  }

  void _configureAnimations({required double direction}) {
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _fadeAnim = Tween<double>(begin: 0.45, end: 1.0).animate(curved);
    _slideAnim = Tween<Offset>(
      begin: Offset(0.03 * direction, 0.0),
      end: Offset.zero,
    ).animate(curved);
  }

  @override
  void didUpdateWidget(covariant SmoothTabView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
    }
    if (oldWidget.currentIndex != widget.currentIndex) {
      final direction =
          widget.currentIndex > oldWidget.currentIndex ? 1.0 : -1.0;
      _configureAnimations(direction: direction);
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnim,
      child: SlideTransition(
        position: _slideAnim,
        child: IndexedStack(
          index: widget.currentIndex,
          children: widget.children,
        ),
      ),
    );
  }
}
