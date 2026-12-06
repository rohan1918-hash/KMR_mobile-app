import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Valley Rush brand tokens, taken from the brand artwork: deep violet on white
/// and lavender, navy-black ink, Poppins type, pill buttons and soft cards.
class Brand {
  Brand._();

  // Violet scale
  static const violet = Color(0xFF7C3AED);
  static const violetDeep = Color(0xFF5B21B6);
  static const violetDarker = Color(0xFF4C1D95);
  static const violetBright = Color(0xFF8B5CF6);
  static const lilac = Color(0xFFA78BFA);
  static const lavender = Color(0xFFF4EEFF);
  static const lavenderTile = Color(0xFFEFE6FF);
  static const lavenderLine = Color(0xFFE6DCFB);

  // Ink & neutrals (tinted toward violet so greys feel chosen)
  static const ink = Color(0xFF120E2E);
  static const inkSoft = Color(0xFF3D3858);
  static const muted = Color(0xFF6E6987);
  static const faint = Color(0xFF9F9AB5);
  static const line = Color(0xFFECE8F5);
  static const page = Color(0xFFF8F6FC);
  static const card = Colors.white;

  // Semantic
  static const success = Color(0xFF15803D);
  static const successBg = Color(0xFFE8F7EE);
  static const warning = Color(0xFFB45309);
  static const warningBg = Color(0xFFFFF4E5);
  static const danger = Color(0xFFDC2626);
  static const dangerBg = Color(0xFFFDECEC);
  static const info = Color(0xFF2563EB);
  static const infoBg = Color(0xFFEAF1FE);
  static const deal = Color(0xFFE11D48);

  static const font = 'Poppins';

  static const LinearGradient hero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [violetDarker, violet, violetBright],
    stops: [0, 0.55, 1],
  );

  static const LinearGradient button = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [violetDeep, Color(0xFF923BF1)],
  );

  static List<BoxShadow> softShadow = [
    BoxShadow(color: violetDarker.withValues(alpha: 0.07), blurRadius: 18, offset: const Offset(0, 6)),
  ];

  static const radius = 16.0;
  static const radiusLg = 20.0;

  /// App-wide theme. Screens inherit white app bars with ink text, violet
  /// accents, pill buttons and Poppins at a consistent type scale.
  static ThemeData theme() {
    final scheme = ColorScheme.fromSeed(
      seedColor: violet,
      primary: violet,
      onPrimary: Colors.white,
      secondary: violetDeep,
      surface: card,
      onSurface: ink,
      error: danger,
      brightness: Brightness.light,
    );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: font);
    final text = base.textTheme.apply(bodyColor: ink, displayColor: ink).copyWith(
          headlineLarge: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: ink, height: 1.2),
          headlineMedium: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: ink, height: 1.25),
          headlineSmall: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: ink, height: 1.3),
          titleLarge: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: ink),
          titleMedium: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: ink),
          titleSmall: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: ink),
          bodyLarge: const TextStyle(fontSize: 15, color: ink, height: 1.5),
          bodyMedium: const TextStyle(fontSize: 14, color: inkSoft, height: 1.5),
          bodySmall: const TextStyle(fontSize: 12, color: muted, height: 1.4),
          labelLarge: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        )
        // The styles above name no font, so without this every body text fell back
        // to the phone's default (Roboto) while buttons and menus were Poppins.
        .apply(fontFamily: font);
    final pill = RoundedRectangleBorder(borderRadius: BorderRadius.circular(28));
    return base.copyWith(
      scaffoldBackgroundColor: page,
      textTheme: text,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: TextStyle(fontFamily: font, fontSize: 18, fontWeight: FontWeight.w600, color: ink),
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: violet,
          foregroundColor: Colors.white,
          disabledBackgroundColor: lavenderLine,
          disabledForegroundColor: faint,
          elevation: 0,
          minimumSize: const Size(64, 50),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: pill,
          textStyle: const TextStyle(fontFamily: font, fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: violet,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 50),
          shape: pill,
          textStyle: const TextStyle(fontFamily: font, fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: violet,
          minimumSize: const Size(64, 48),
          side: const BorderSide(color: lavenderLine, width: 1.4),
          shape: pill,
          textStyle: const TextStyle(fontFamily: font, fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: violet,
          textStyle: const TextStyle(fontFamily: font, fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: const TextStyle(color: faint, fontSize: 14),
        labelStyle: const TextStyle(color: muted, fontSize: 14),
        floatingLabelStyle: const TextStyle(color: violet),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: line)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: line)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: violet, width: 1.6)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: danger)),
        focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: danger, width: 1.6)),
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius), side: const BorderSide(color: line)),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: Colors.white,
        selectedColor: lavenderTile,
        side: const BorderSide(color: line),
        labelStyle: const TextStyle(fontFamily: font, fontSize: 13, color: inkSoft, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      dividerTheme: const DividerThemeData(color: line, thickness: 1, space: 1),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        titleTextStyle: const TextStyle(fontFamily: font, fontSize: 18, fontWeight: FontWeight.w700, color: ink),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: ink,
        contentTextStyle: const TextStyle(fontFamily: font, color: Colors.white, fontSize: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : null),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? violet : null),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: violet),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: lavenderTile,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
              fontFamily: font,
              fontSize: 11,
              fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
              color: s.contains(WidgetState.selected) ? violet : muted,
            )),
        iconTheme: WidgetStateProperty.resolveWith((s) =>
            IconThemeData(color: s.contains(WidgetState.selected) ? violet : muted, size: 24)),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: violet,
        unselectedLabelColor: muted,
        indicatorColor: violet,
        labelStyle: TextStyle(fontFamily: font, fontSize: 14, fontWeight: FontWeight.w600),
        unselectedLabelStyle: TextStyle(fontFamily: font, fontSize: 14, fontWeight: FontWeight.w500),
      ),
    );
  }
}
