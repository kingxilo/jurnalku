import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/smooth_controls.dart';
import '../../admin/screens/admin_shell.dart';
import '../../penjual/screens/penjual_shell.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscurePass = true;
  bool _isLoading = false;

  // Role Tab Pilihan: 'admin' atau 'penjual'
  String _selectedRole = 'admin';

  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animCtrl,
        curve: const Interval(0.1, 0.9, curve: Curves.easeOut),
      ),
    );

    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animCtrl,
        curve: const Interval(0.1, 0.9, curve: Curves.easeOutCubic),
      ),
    );

    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final auth = context.read<AuthProvider>();
      final success = await auth.signIn(
        _emailCtrl.text.trim(),
        _passCtrl.text,
      );

      if (!mounted) return;

      if (success) {
        final user = auth.currentUser;
        if (user == null) {
          await auth.signOut();
          if (!mounted) return;
          _showErrorSnackBar('Data pengguna tidak ditemukan. Silakan coba lagi.');
          return;
        }
        final userRole = user.role.toLowerCase();
        final isRoleAdmin = userRole == 'admin';
        final isRoleSeller = userRole == 'seller' || userRole == 'penjual';

        // Validasi tab role dengan role Firestore
        if (_selectedRole == 'admin' && !isRoleAdmin) {
          await auth.signOut();
          if (!mounted) return;
          _showErrorSnackBar(
            'Akun ini terdaftar sebagai Penjual. Silakan pilih tab Penjual untuk Login.',
          );
          return;
        }

        if (_selectedRole == 'penjual' && !isRoleSeller) {
          await auth.signOut();
          if (!mounted) return;
          _showErrorSnackBar(
            'Akun ini terdaftar sebagai Admin. Silakan pilih tab Admin untuk Login.',
          );
          return;
        }

        Widget destination =
            isRoleAdmin ? const AdminShell() : const PenjualShell();

        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => destination,
            transitionsBuilder: (_, anim, __, child) => FadeTransition(
              opacity: anim,
              child: child,
            ),
            transitionDuration: const Duration(milliseconds: 300),
          ),
        );
      } else {
        _showErrorSnackBar(auth.errorMessage ?? 'Email atau password salah.');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline_rounded,
                color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 4),
        backgroundColor: AppTheme.danger,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mediaPadding = MediaQuery.paddingOf(context);
    final topInset = mediaPadding.top;
    final bottomInset = mediaPadding.bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: AppTheme.bgMain,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppTheme.bgMain,
        body: LayoutBuilder(
          builder: (context, constraints) {
            // Jaga blok Login tetap seimbang di tengah vertikal (seperti Center),
            // sembari layer kuning ikut memanjang dinamis dari y=0 hingga memeluk
            // tombol Admin/Penjual persis seperti di tampilan Web.
            final dynamicTopGap =
                ((constraints.maxHeight - topInset - bottomInset - 610) * 0.48)
                    .clamp(24.0, 128.0);

            return SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: FadeTransition(
                opacity: _fadeAnim,
                child: SlideTransition(
                  position: _slideAnim,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ── Hero Section: Yellow Backdrop terikat langsung ke Header & Switcher ──
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(
                            bottom: 14,
                            child: ClipRRect(
                              key: const ValueKey('login-hero-backdrop'),
                              borderRadius: const BorderRadius.vertical(
                                bottom: Radius.circular(38),
                              ),
                              child: Container(
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Color(0xFFFAFD16),
                                      Color(0xFFFFF56E),
                                    ],
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                  ),
                                ),
                                child: Stack(
                                  children: [
                                    Positioned(
                                      top: topInset - 45,
                                      right: -35,
                                      child: Container(
                                        width: 170,
                                        height: 170,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Colors.white
                                              .withValues(alpha: 0.28),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      bottom: -30,
                                      left: -40,
                                      child: Container(
                                        width: 145,
                                        height: 145,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Colors.white
                                              .withValues(alpha: 0.22),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      top: topInset + dynamicTopGap * 0.55,
                                      left: 28,
                                      child: Container(
                                        width: 48,
                                        height: 48,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Colors.white
                                              .withValues(alpha: 0.24),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 420),
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  24,
                                  topInset + dynamicTopGap,
                                  24,
                                  0,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    // ── Brand Header (Logo Gambar Resmi Jurnalku berbingkai putih) ──
                                    Center(
                                      child: Column(
                                        children: [
                                          AppLogo(
                                            size: 90,
                                            borderRadius: 24,
                                            border: Border.all(
                                              color: Colors.white,
                                              width: 3,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black
                                                    .withValues(alpha: 0.10),
                                                blurRadius: 18,
                                                offset: const Offset(0, 6),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 14),
                                          Text(
                                            'Jurnalku',
                                            style: AppTheme.brandTitle(
                                              fontSize: 28,
                                              fontWeight: FontWeight.w900,
                                              color: AppTheme.textMain,
                                              letterSpacing: -0.5,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          const Text(
                                            'Coffee Bikes • Sistem Manajemen & POS',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              color: AppTheme.blackSoft,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    const SizedBox(height: 22),

                                    // ── 2 Role Tab Switcher: Admin / Penjual (Sliding Pill) ──
                                    SmoothSegmentedControl<String>(
                                      key: const ValueKey(
                                          'login-role-switcher'),
                                      height: 44,
                                      borderRadius: 16,
                                      fontSize: 13,
                                      backgroundColor: Colors.white,
                                      containerShadow: AppTheme.cardShadow,
                                      selectedValue: _selectedRole,
                                      onChanged: (val) =>
                                          setState(() => _selectedRole = val),
                                      options: const [
                                        SmoothSegmentOption(
                                          value: 'admin',
                                          label: 'Admin',
                                        ),
                                        SmoothSegmentOption(
                                          value: 'penjual',
                                          label: 'Penjual',
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      // ── Form Card & Footer ──
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                                24, 18, 24, bottomInset + 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [

                            // ── Login Card (Clean White Surface with subtle shadow) ──
                            Container(
                              padding: const EdgeInsets.all(26),
                              decoration: BoxDecoration(
                                color: AppTheme.bgCard,
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(color: AppTheme.borderColor),
                                boxShadow: AppTheme.cardShadow,
                              ),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Email Field (Teks Hitam)
                                    const Text(
                                      'Email',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.textMain,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    TextFormField(
                                      controller: _emailCtrl,
                                      keyboardType: TextInputType.emailAddress,
                                      textInputAction: TextInputAction.next,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.textMain,
                                      ),
                                      decoration: const InputDecoration(
                                        hintText: 'nama@domain.com',
                                        prefixIcon: Icon(Icons.email_outlined,
                                            size: 18, color: AppTheme.textDim),
                                      ),
                                      validator: (val) {
                                        if (val == null || val.trim().isEmpty) {
                                          return 'Email wajib diisi';
                                        }
                                        if (!val.contains('@')) {
                                          return 'Format email tidak valid';
                                        }
                                        return null;
                                      },
                                    ),

                                    const SizedBox(height: 16),

                                    // Password Field (Teks Hitam)
                                    const Text(
                                      'Password',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.textMain,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    TextFormField(
                                      controller: _passCtrl,
                                      obscureText: _obscurePass,
                                      textInputAction: TextInputAction.done,
                                      onFieldSubmitted: (_) => _handleLogin(),
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.textMain,
                                      ),
                                      decoration: InputDecoration(
                                        hintText: 'Masukkan password',
                                        prefixIcon: const Icon(
                                            Icons.lock_outline_rounded,
                                            size: 18,
                                            color: AppTheme.textDim),
                                        suffixIcon: IconButton(
                                          icon: Icon(
                                            _obscurePass
                                                ? Icons.visibility_off_outlined
                                                : Icons.visibility_outlined,
                                            size: 18,
                                            color: AppTheme.textDim,
                                          ),
                                          onPressed: () {
                                            setState(() =>
                                                _obscurePass = !_obscurePass);
                                          },
                                        ),
                                      ),
                                      validator: (val) {
                                        if (val == null || val.trim().isEmpty) {
                                          return 'Password wajib diisi';
                                        }
                                        if (val.length < 6) {
                                          return 'Password minimal 6 karakter';
                                        }
                                        return null;
                                      },
                                    ),

                                    const SizedBox(height: 24),

                                    // Tombol Login (Yellow Gradient Button with Solid Black Text)
                                    Container(
                                      width: double.infinity,
                                      height: 50,
                                      decoration: BoxDecoration(
                                        gradient: AppTheme.yellowButtonGradient,
                                        borderRadius: BorderRadius.circular(14),
                                        boxShadow: AppTheme.primaryShadow,
                                      ),
                                      child: ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.transparent,
                                          shadowColor: Colors.transparent,
                                          foregroundColor: AppTheme.textMain,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(14),
                                          ),
                                        ),
                                        onPressed: _isLoading ? null : _handleLogin,
                                        child: _isLoading
                                            ? const SizedBox(
                                                width: 20,
                                                height: 20,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: AppTheme.textMain,
                                                ),
                                              )
                                            : const Text(
                                                'Login',
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w900,
                                                  color: AppTheme.textMain,
                                                  letterSpacing: 0.3,
                                                ),
                                              ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Link Buat Akun (Teks Hitam)
                            Center(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text(
                                    'Belum punya akun? ',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: AppTheme.textMuted,
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => const RegisterScreen(),
                                        ),
                                      );
                                    },
                                    child: const Text(
                                      'Buat Akun',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.textMain,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 8),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
          },
        ),
      ),
    );
  }
}
