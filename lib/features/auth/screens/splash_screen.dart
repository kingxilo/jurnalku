import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_theme.dart';
import 'login_screen.dart';
import '../../admin/screens/admin_shell.dart';
import '../../penjual/screens/penjual_shell.dart';
import '../../../core/widgets/app_logo.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _mainCtrl;
  late AnimationController _pulseCtrl;
  late AnimationController _floatCtrl;
  late AnimationController _steamCtrl;

  // Entrance animations
  late Animation<double> _iconScale;
  late Animation<double> _iconOpacity;
  late Animation<double> _titleOpacity;
  late Animation<Offset> _titleSlide;
  late Animation<double> _badgeOpacity;
  late Animation<double> _loaderOpacity;

  // Ambient pulse rings
  late Animation<double> _pulseScale1;
  late Animation<double> _pulseOpacity1;
  late Animation<double> _pulseScale2;
  late Animation<double> _pulseOpacity2;

  // Gentle floating bob
  late Animation<double> _floatAnim;

  @override
  void initState() {
    super.initState();

    // ── Main entrance controller (smooth & elegant) ──
    _mainCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _iconScale = Tween<double>(begin: 0.2, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainCtrl,
        curve: const Interval(0.0, 0.55, curve: Curves.elasticOut),
      ),
    );

    _iconOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainCtrl,
        curve: const Interval(0.0, 0.30, curve: Curves.easeIn),
      ),
    );

    _titleOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainCtrl,
        curve: const Interval(0.30, 0.65, curve: Curves.easeOut),
      ),
    );

    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _mainCtrl,
        curve: const Interval(0.30, 0.70, curve: Curves.easeOutCubic),
      ),
    );

    _badgeOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainCtrl,
        curve: const Interval(0.50, 0.80, curve: Curves.easeOut),
      ),
    );

    _loaderOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainCtrl,
        curve: const Interval(0.65, 0.90, curve: Curves.easeIn),
      ),
    );

    // ── Ambient pulse ring controller ──
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    _pulseScale1 = Tween<double>(begin: 1.0, end: 1.9).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeOutQuad),
    );
    _pulseOpacity1 = Tween<double>(begin: 0.45, end: 0.0).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeOutQuad),
    );

    _pulseScale2 = Tween<double>(begin: 1.0, end: 2.3).animate(
      CurvedAnimation(
        parent: _pulseCtrl,
        curve: const Interval(0.2, 1.0, curve: Curves.easeOutQuad),
      ),
    );
    _pulseOpacity2 = Tween<double>(begin: 0.35, end: 0.0).animate(
      CurvedAnimation(
        parent: _pulseCtrl,
        curve: const Interval(0.2, 1.0, curve: Curves.easeOutQuad),
      ),
    );

    // ── Gentle floating bobbing controller ──
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _floatAnim = Tween<double>(begin: -4.0, end: 4.0).animate(
      CurvedAnimation(parent: _floatCtrl, curve: Curves.easeInOutSine),
    );

    // ── Coffee steam wave controller ──
    _steamCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );

    // Start entrance immediately
    _mainCtrl.forward();

    // Start looped ambient animations
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) {
        _pulseCtrl.repeat();
        _floatCtrl.repeat(reverse: true);
        _steamCtrl.repeat();
      }
    });

    _checkAuthAndNavigate();
  }

  Future<void> _checkAuthAndNavigate() async {
    final startTime = DateTime.now();
    final auth = context.read<AuthProvider>();

    // 1. Tunggu verifikasi sesi Firebase Auth + Firestore selesai (timeout maksimal 5000ms)
    while (mounted && !auth.isSessionVerified) {
      if (DateTime.now().difference(startTime).inMilliseconds > 5000) break;
      await Future.delayed(const Duration(milliseconds: 50));
    }

    // 2. Tampilkan splash screen dengan nyaman (~1800ms / 1.8 detik)
    // agar animasi logo, badge, uap kopi & teks terbaca dengan baik
    final elapsed = DateTime.now().difference(startTime).inMilliseconds;
    if (elapsed < 1800) {
      await Future.delayed(Duration(milliseconds: 1800 - elapsed));
    }

    if (!mounted) return;

    final currentAuth = context.read<AuthProvider>();

    Widget destination;
    if (currentAuth.isLoggedIn && currentAuth.isSessionVerified) {
      if (currentAuth.isAdmin) {
        destination = const AdminShell();
      } else {
        destination = const PenjualShell();
      }
    } else {
      destination = const LoginScreen();
    }

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => destination,
        transitionsBuilder: (_, anim, __, child) => FadeTransition(
          opacity: CurvedAnimation(parent: anim, curve: Curves.easeInOut),
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  @override
  void dispose() {
    _mainCtrl.dispose();
    _pulseCtrl.dispose();
    _floatCtrl.dispose();
    _steamCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: AnimatedBuilder(
        animation: Listenable.merge([_mainCtrl, _pulseCtrl, _floatCtrl, _steamCtrl]),
        builder: (_, __) => Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: AppTheme.authBgGradient,
          ),
          child: SafeArea(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(flex: 3),

                  // ── Animated App Logo Badge with Glowing Rings & Steam ──
                  Transform.translate(
                    offset: Offset(0, _floatAnim.value),
                    child: Stack(
                      alignment: Alignment.center,
                      clipBehavior: Clip.none,
                      children: [
                        // Ambient Pulse Ring 2 (Outer)
                        Opacity(
                          opacity: (_pulseOpacity2.value * _iconOpacity.value).clamp(0.0, 1.0),
                          child: Transform.scale(
                            scale: _pulseScale2.value,
                            child: Container(
                              width: 96,
                              height: 96,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppTheme.primary.withValues(alpha: 0.6),
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Ambient Pulse Ring 1 (Inner)
                        Opacity(
                          opacity: (_pulseOpacity1.value * _iconOpacity.value).clamp(0.0, 1.0),
                          child: Transform.scale(
                            scale: _pulseScale1.value,
                            child: Container(
                              width: 96,
                              height: 96,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppTheme.primary.withValues(alpha: 0.25),
                                border: Border.all(
                                  color: AppTheme.yellowDark.withValues(alpha: 0.5),
                                  width: 2.0,
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Animated Rising Steam above logo
                        Positioned(
                          top: -26,
                          child: Opacity(
                            opacity: _iconOpacity.value,
                            child: CustomPaint(
                              size: const Size(40, 24),
                              painter: _CoffeeSteamPainter(progress: _steamCtrl.value),
                            ),
                          ),
                        ),

                        // Main Official App Logo (berbingkai putih bersih)
                        Opacity(
                          opacity: _iconOpacity.value,
                          child: Transform.scale(
                            scale: _iconScale.value,
                            child: AppLogo(
                              size: 98,
                              borderRadius: 28,
                              border: Border.all(
                                color: Colors.white,
                                width: 3.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ── Brand Title & Tagline ──
                  Opacity(
                    opacity: _titleOpacity.value,
                    child: SlideTransition(
                      position: _titleSlide,
                      child: Column(
                        children: [
                          Text(
                            'Jurnalku',
                            style: AppTheme.brandTitle(
                              fontSize: 36,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.textMain,
                              letterSpacing: -0.6,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Coffee Bikes • Sistem Manajemen & POS',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textMuted,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Yellow Brand Badge Pill
                  Opacity(
                    opacity: _badgeOpacity.value,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppTheme.primary,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppTheme.yellowDark,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.storefront_rounded, size: 14, color: Colors.black),
                          SizedBox(width: 6),
                          Text(
                            'Sistem Manajemen & POS Jurnalku',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Colors.black,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const Spacer(flex: 3),

                  // ── Animated Loading Dots / Indicator ──
                  Opacity(
                    opacity: _loaderOpacity.value,
                    child: const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.black,
                            ),
                          ),
                        ),
                        SizedBox(height: 10),
                        Text(
                          'Menyiapkan sistem...',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.black,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Realistic waving coffee steam animation painter
class _CoffeeSteamPainter extends CustomPainter {
  final double progress;

  _CoffeeSteamPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.primary.withValues(alpha: 0.5)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final w = size.width;
    final h = size.height;

    // Draw 3 gentle steam wisps
    final xOffsets = [w * 0.3, w * 0.5, w * 0.7];
    final wavePhases = [0.0, 1.2, 2.4];

    for (int i = 0; i < 3; i++) {
      final path = Path();
      final startX = xOffsets[i];
      final phase = wavePhases[i];

      final currentAlpha = ((1.0 - progress) * 0.45).clamp(0.0, 0.45);
      paint.color = AppTheme.primaryDark.withValues(alpha: currentAlpha);

      path.moveTo(startX, h);
      final midY = h * 0.5 - (progress * 6);
      final endY = 0.0 - (progress * 8);

      final curveOffset = math.sin((progress * 2 * math.pi) + phase) * 4.0;

      path.quadraticBezierTo(
        startX + curveOffset,
        midY,
        startX - curveOffset,
        endY.clamp(0.0, h),
      );

      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CoffeeSteamPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
