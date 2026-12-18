import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // ─── Color Palette (Brand Yellow #FAFD16 from Logo - Modern & Cohesive) ─────
  // Brand Yellow (Kuning Terang Enerjik dari Logo Gambar)
  static const Color yellow = Color(0xFFFAFD16); // Warna Kuning Asli Logo (#FAFD16)
  static const Color yellowSoft = Color(0xFFFEFDC6); // Soft delicate yellow cream
  static const Color yellowDark = Color(0xFFE6E800); // Kontras kuning tajam
  static const Color yellowLight = Color(0xFFFFFEEB); // Warm delicate cream tint
  static const Color yellowTint = Color(0xFFFEFDC6); // Solid soft yellow pastel

  // Clean Modern Dark Neutral (Hitam Solid Sesuai Request "Warna teks harus hitam")
  static const Color black = Color(0xFF000000); // Solid Pure Black
  static const Color blackMedium = Color(0xFF1E242B);
  static const Color blackSoft = Color(0xFF374151);

  // Backgrounds (Warm Cream Ivory & Putih Bersih - Terang, Hangat & Tidak Polos)
  static const Color bgMain = Color(0xFFFAF8F2); // Warm Ivory Cream Scaffold
  static const Color bgCard = Color(0xFFFFFFFF); // Putih Bersih Cards
  static const Color bgCardElevated = Color(0xFFF3F0E6); // Warm Soft Cream Surface
  static const Color bgSidebar = Color(0xFFFAFD16); // Kuning Identik Brand (#FAFD16)

  // Inputs & Search (Bersih & Solid)
  static const Color bgInput = Color(0xFFFFFFFF); // Putih Bersih Input
  static const Color bgSearch = Color(0xFFFFFFFF); // Putih Bersih Search
  static const Color borderSearch = Color(0xFFE7E2D5); // Warm Border Search

  // Primary Theme Tokens (Yellow Brand #FAFD16)
  static const Color primary = Color(0xFFFAFD16); // Kuning Brand Logo Utama
  static const Color primaryDark = Color(0xFF000000); // Hitam Solid untuk Teks Kontras
  static const Color primaryLight = Color(0xFFFEFDC6); // Soft Yellow Tint
  static const Color primaryContainer = Color(0xFFFAFD16); // Kuning Pill Surface
  static const Color splashBg = Color(0xFFFAFD16); // Kuning Splash Surface

  // Backward-compatibility Aliases
  static const Color secondary = Color(0xFFF2E600);
  static const Color secondaryContainer = Color(0xFFFEFDC6);
  static const Color coffeeBrown = Color(0xFF000000);
  static const Color coffeeBrownDark = Color(0xFF14181D);
  static const Color coffeeBrownLight = Color(0xFFFEFDC6);
  static const Color coffeeBrownMedium = Color(0xFF1E242B);
  static const Color warmBrown = Color(0xFF000000);
  static const Color warmBrownLight = Color(0xFFFEFDC6);
  static const Color accent = Color(0xFFFAFD16);
  static const Color accentWarm = Color(0xFFE6E800);

  // Semantic Accents (HIJAU & MERAH TETAP! Jangan dirubah tab on / off)
  static const Color success = Color(0xFF10B981); // Hijau (ON / Buka / Sukses)
  static const Color successBg = Color(0xFFDCFCE7); // Solid Soft Green
  static const Color danger = Color(0xFFEF4444); // Merah (OFF / Tutup / Batal)
  static const Color dangerBg = Color(0xFFFEE2E2); // Solid Soft Red
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningBg = Color(0xFFFEF3C7);
  static const Color info = Color(0xFF2563EB);
  static const Color infoBg = Color(0xFFDBEAFE);

  // Text & Borders ("Warna teks harus hitam", Abu-abu untuk Border & Muted)
  static const Color textMain = Color(0xFF000000); // Solid Black (Teks Utama)
  static const Color textMuted = Color(0xFF4B5563); // Abu-abu Gelap Terbaca (Subtitle)
  static const Color textDim = Color(0xFF6B7280); // Abu-abu Netral (Hint / Placeholder)
  static const Color textAccent = Color(0xFF000000); // Solid Black
  static const Color borderColor = Color(0xFFEAE5D9); // Warm Soft Border
  static const Color heroYellowBorder = Color(0xFFE5DF54); // Golden Border Hero Card

  // ─── Yellow Gradients (Modern & Elegant for Auth/Hero/Badges) ─────
  static const LinearGradient yellowGradient = LinearGradient(
    colors: [
      Color(0xFFFAFD16), // Kuning Logo
      Color(0xFFFFF04A), // Bright Canary
      Color(0xFFFFFAD1), // Delicate Warm Yellow
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient yellowSoftGradient = LinearGradient(
    colors: [
      Color(0xFFFAFD16),
      Color(0xFFFFFDE0),
      Colors.white,
    ],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient yellowButtonGradient = LinearGradient(
    colors: [
      Color(0xFFFAFD16), // Kuning Logo
      Color(0xFFE6E800), // Rich Golden Accent
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Gradient Hero Terang (Kuning Brand -> Buttercream Lembut, tanpa blok hitam)
  static const LinearGradient heroYellowCreamGradient = LinearGradient(
    colors: [
      Color(0xFFFAFD16),
      Color(0xFFFFF678),
      Color(0xFFFFFCE0),
    ],
    stops: [0.0, 0.55, 1.0],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Gradient Menarik Khusus Halaman Login & Sign In (Kuning Terang Logo ke Cream & Warm Ivory)
  static const LinearGradient authBgGradient = LinearGradient(
    colors: [
      Color(0xFFFAFD16), // Kuning Logo #FAFD16 Terang di Bagian Atas
      Color(0xFFFFF566), // Transisi Kuning Cerah Menarik
      Color(0xFFFFFDE6), // Cream Lembut
      Color(0xFFFAF8F2), // Warm Ivory Bersih di Bagian Bawah
    ],
    stops: [0.0, 0.28, 0.65, 1.0],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // ─── Shadows (Warm, Soft & Layered) ───────────────────────────
  static List<BoxShadow> get cardShadow => [
        const BoxShadow(
          color: Color.fromRGBO(28, 25, 23, 0.045),
          blurRadius: 14,
          offset: Offset(0, 4),
        ),
        const BoxShadow(
          color: Color.fromRGBO(28, 25, 23, 0.02),
          blurRadius: 4,
          offset: Offset(0, 1),
        ),
      ];

  static List<BoxShadow> get heroShadow => [
        BoxShadow(
          color: const Color(0xFFE6E800).withValues(alpha: 0.28),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
        const BoxShadow(
          color: Color.fromRGBO(28, 25, 23, 0.05),
          blurRadius: 10,
          offset: Offset(0, 2),
        ),
      ];

  static List<BoxShadow> get primaryShadow => [
        BoxShadow(
          color: const Color(0xFFFAFD16).withValues(alpha: 0.35),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ];

  // ─── E-Commerce Trendy Brand Typography (Urbanist) ───────────────
  static TextStyle brandTitle({
    double fontSize = 28,
    FontWeight fontWeight = FontWeight.w900,
    Color color = textMain,
    double letterSpacing = -0.5,
  }) {
    return GoogleFonts.urbanist(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }

  // ─── Text Theme (Outfit - Clean, Modern, Geometric, Semua Teks Hitam) ─────────────
  static TextTheme get _textTheme => GoogleFonts.outfitTextTheme(
        const TextTheme(
          displayLarge: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w800,
            color: textMain,
            letterSpacing: -0.6,
          ),
          displayMedium: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: textMain,
            letterSpacing: -0.4,
          ),
          headlineLarge: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: textMain,
            letterSpacing: -0.3,
          ),
          headlineMedium: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: textMain,
            letterSpacing: -0.2,
          ),
          headlineSmall: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: textMain,
          ),
          titleLarge: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: textMain,
          ),
          titleMedium: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: textMain,
          ),
          titleSmall: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: textMain,
          ),
          bodyLarge: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: textMain,
          ),
          bodyMedium: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: textMain,
          ),
          bodySmall: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: textMuted,
          ),
          labelLarge: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: textMain,
            letterSpacing: 0.1,
          ),
          labelMedium: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: textMain,
            letterSpacing: 0.05,
          ),
          labelSmall: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: textMuted,
            letterSpacing: 0.05,
          ),
        ),
      );

  // ─── Main Light Theme ─────────────────────────────────────────
  static ThemeData get lightTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        splashFactory: InkRipple.splashFactory,
        scaffoldBackgroundColor: bgMain,
        colorScheme: const ColorScheme.light(
          primary: primary,
          secondary: secondary,
          surface: bgCard,
          error: danger,
          onPrimary: textMain, // Hitam di atas Kuning
          onSecondary: textMain, // Hitam di atas Secondary
          onSurface: textMain, // Hitam di atas Putih/Surface
          onError: Colors.white,
          outline: borderColor,
          primaryContainer: primaryContainer,
          secondaryContainer: primaryContainer,
        ),
        textTheme: _textTheme,
        progressIndicatorTheme: const ProgressIndicatorThemeData(
          color: Color(0xFF2196F3),
        ),
        textSelectionTheme: const TextSelectionThemeData(
          cursorColor: textMain,
          selectionColor: Color(0x35FAFD16),
          selectionHandleColor: textMain,
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: bgSidebar,
          foregroundColor: textMain,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          surfaceTintColor: Colors.transparent,
          titleTextStyle: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: textMain,
            letterSpacing: -0.2,
          ),
          iconTheme: const IconThemeData(color: textMain),
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Colors.white,
          selectedItemColor: textMain,
          unselectedItemColor: textDim,
          elevation: 4,
          type: BottomNavigationBarType.fixed,
          selectedLabelStyle: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: textMain,
          ),
          unselectedLabelStyle: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: primaryContainer,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          iconTheme: WidgetStateProperty.resolveWith(
            (states) => IconThemeData(
              color: states.contains(WidgetState.selected) ? textMain : textDim,
            ),
          ),
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => TextStyle(
              fontSize: 11,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w800
                  : FontWeight.w500,
              color: states.contains(WidgetState.selected) ? textMain : textDim,
            ),
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: primary,
          foregroundColor: textMain,
          elevation: 3,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: textMain,
            elevation: 0,
            shadowColor: Colors.transparent,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: textMain,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: textMain,
            side: const BorderSide(color: borderSearch),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: textMain,
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: textMain,
            textStyle: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: textMain,
            ),
          ),
        ),
        tabBarTheme: const TabBarThemeData(
          indicatorColor: textMain,
          labelColor: textMain,
          unselectedLabelColor: textMuted,
          labelStyle: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: textMain,
          ),
          unselectedLabelStyle: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: bgInput,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: borderSearch),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: borderSearch),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: textMain, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: danger),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: danger, width: 1.5),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
          hintStyle: const TextStyle(
            color: textDim,
            fontWeight: FontWeight.w400,
            fontSize: 13,
          ),
          labelStyle: const TextStyle(
            color: textMain,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
          prefixIconColor: textDim,
          suffixIconColor: textDim,
        ),
        cardTheme: CardThemeData(
          color: bgCard,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: borderColor),
          ),
          margin: EdgeInsets.zero,
        ),
        dividerTheme: const DividerThemeData(
          color: borderColor,
          thickness: 1,
          space: 0,
        ),
        chipTheme: ChipThemeData(
          backgroundColor: bgCardElevated,
          selectedColor: primary,
          secondarySelectedColor: primary,
          labelStyle: const TextStyle(
            color: textMain,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
          secondaryLabelStyle: const TextStyle(
            color: textMain,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
          side: const BorderSide(color: borderColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: textMain,
          contentTextStyle: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          behavior: SnackBarBehavior.floating,
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: borderColor),
          ),
        ),
        // ON / OFF Switch (TETAP HIJAU & MERAH!)
        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.selected) ? success : danger,
          ),
          trackColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? successBg
                : dangerBg,
          ),
        ),
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: CupertinoPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
            TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
            TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
            TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
          },
        ),
      );
}
