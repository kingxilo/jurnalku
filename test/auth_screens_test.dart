import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:kopi_jurnal/core/providers/auth_provider.dart';
import 'package:kopi_jurnal/core/theme/app_theme.dart';
import 'package:kopi_jurnal/features/auth/screens/login_screen.dart';
import 'package:kopi_jurnal/features/auth/screens/register_screen.dart';

void main() {
  testWidgets('LoginScreen renders required elements',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LoginScreen(),
        ),
      ),
    );

    // Initial pump & settle animation
    await tester.pumpAndSettle();

    expect(find.text('Jurnalku'), findsOneWidget);
    expect(find.text('Coffee Bikes • Sistem Manajemen & POS'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);
    expect(find.text('Penjual'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Belum punya akun? '), findsOneWidget);
    expect(find.text('Buat Akun'), findsOneWidget);
  });

  testWidgets('RegisterScreen renders role selection and admin code conditional field',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RegisterScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Jurnalku'), findsOneWidget);
    expect(find.text('Buat Akun'), findsOneWidget);
    expect(find.text('Nama Lengkap'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Konfirmasi Password'), findsOneWidget);
    expect(find.text('Penjual'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);

    // Initially Penjual is selected, so Kode Admin should not be present
    expect(find.text('Kode Admin'), findsNothing);

    // Tap on Admin role selector
    await tester.tap(find.text('Admin'));
    await tester.pumpAndSettle();

    // Now Kode Admin should be displayed
    expect(find.text('Kode Admin'), findsOneWidget);

    // Tap back to Penjual
    await tester.tap(find.text('Penjual'));
    await tester.pumpAndSettle();

    expect(find.text('Kode Admin'), findsNothing);
  });

  testWidgets(
      'LoginScreen yellow hero backdrop aligns precisely with switcher on tall Android viewport',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const MediaQuery(
            data: MediaQueryData(
              size: Size(412, 915),
              padding: EdgeInsets.only(top: 38, bottom: 24),
            ),
            child: LoginScreen(),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    final backdropRect =
        tester.getRect(find.byKey(const ValueKey('login-hero-backdrop')));
    final subtitleRect =
        tester.getRect(find.text('Coffee Bikes • Sistem Manajemen & POS'));
    final switcherRect =
        tester.getRect(find.byKey(const ValueKey('login-role-switcher')));
    final footerRect = tester.getRect(find.text('Buat Akun'));

    // Yellow hero starts at very top (behind Android status bar)
    expect(backdropRect.top, closeTo(0.0, 0.5));
    // Subtitle sits comfortably inside the yellow backdrop (never cut off!)
    expect(subtitleRect.bottom, lessThan(backdropRect.bottom - 16));
    // Bottom edge of yellow hero wraps cleanly over the Admin/Penjual switcher
    expect(backdropRect.bottom, greaterThan(switcherRect.top));
    expect(backdropRect.bottom, lessThan(switcherRect.bottom));
    // Vertically balanced (not crammed to top leaving a huge bottom gap)
    expect(footerRect.bottom, greaterThan(700.0));
  });
}
