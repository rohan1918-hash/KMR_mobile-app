import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Valley Rush design tokens aligned 1:1 with `ValleyRush_Ios`:
/// Gallery White, Deep Obsidian, and Burnished Saffron Gold with Liquid Glass surfaces.
class Brand {
  Brand._();

  // ── Obsidian & Gallery neutrals ─────────────────────────────────────────────
  static const obsidian = Color(0xFF111317);
  static const obsidianPage = Color(0xFF0C0D10);
  static const obsidianElevated = Color(0xFF17191F);
  static const obsidianSurface = Color(0xFF111318);
  static const obsidianSoft = Color(0xFF1C1E25);
  static const obsidianTile = Color(0xFF23262F);
  static const obsidianLine = Color(0xFF292C35);
  static const obsidianAction = Color(0xFF151821);
  static const obsidianActionDeep = Color(0xFF0C0E14);

  // ── Burnished Saffron Gold & Bronze accents ────────────────────────────────
  static const saffron = Color(0xFFB56E15);
  static const saffronDeep = Color(0xFF8E530B);
  static const saffronDarker = Color(0xFF99540B);
  static const saffronBright = Color(0xFFF0B95A);
  static const saffronLight = Color(0xFFF2BC5E);
  static const saffronChampagne = Color(0xFFF7D388);
  static const saffronAction = Color(0xFFC87A19);
  static const saffronActionDark = Color(0xFFC27317);

  // ── Gallery White & neutral stone surfaces ─────────────────────────────────
  static const ink = Color(0xFF111317);
  static const inkSoft = Color(0xFF3D414A);
  static const muted = Color(0xFF6D727E);
  static const faint = Color(0xFF9CA1AD);
  static const line = Color(0xFFE5E4DE);
  static const page = Color(0xFFF5F5F2);
  static const surfaceSoft = Color(0xFFFAF9F6);
  static const card = Colors.white;
  static const stone = Color(0xFFF0EFEA);
  static const stoneTile = Color(0xFFE9E7E0);
  static const stoneLine = Color(0xFFDCDAD2);
  static const lilacStone = Color(0xFFC6B79E);
  static const lilacStoneDark = Color(0xFF6E6454);
  static const studioLight = Color(0xFFFFFFFF);
  static const studioDark = Color(0xFFF3F2EE);

  // ── Semantic status colors ─────────────────────────────────────────────────
  static const success = Color(0xFF15803D);
  static const successDark = Color(0xFF4ADE80);
  static const successBg = Color(0xFFE8F7EE);
  static const successDarkBg = Color(0xFF122D1D);
  static const warning = Color(0xFFB45309);
  static const warningDark = Color(0xFFFBBF24);
  static const warningBg = Color(0xFFFFF4E5);
  static const warningDarkBg = Color(0xFF33220D);
  static const danger = Color(0xFFDC2626);
  static const dangerDark = Color(0xFFF87171);
  static const dangerBg = Color(0xFFFDECEC);
  static const dangerDarkBg = Color(0xFF351517);
  static const info = Color(0xFF2563EB);
  static const infoDark = Color(0xFF60A5FA);
  static const infoBg = Color(0xFFEAF1FE);
  static const infoDarkBg = Color(0xFF12223C);
  static const deal = Color(0xFFD9264E);
  static const dealDark = Color(0xFFFB7185);

  // ── Backward-compatible aliases (matching iOS Brand.swift names) ───────────
  static const violet = saffron;
  static const violetDeep = saffronDeep;
  static const violetDarker = obsidianActionDeep;
  static const violetBright = saffronBright;
  static const lilac = lilacStone;
  static const lavender = stone;
  static const lavenderTile = stoneTile;
  static const lavenderLine = stoneLine;
  static const saffronMist = stone;
  static const saffronTile = stoneTile;
  static const saffronLine = stoneLine;
  static const saffronDarkTile = obsidianTile;
  static const saffronDarkLine = Color(0xFF2E323D);

  static const font = 'Poppins';

  static const LinearGradient hero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0D0F14), Color(0xFF171A22), Color(0xFF2B2113)],
    stops: [0.0, 0.56, 1.0],
  );

  /// Light mode CTA: Deep Obsidian pill (`0xFF0C0E14` → `0xFF151821`).
  static const LinearGradient button = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [obsidianActionDeep, obsidianAction],
  );

  /// Dark mode CTA: Rich Burnished Saffron Gold (`0xFF99540B` → `0xFFC27317`).
  static const LinearGradient buttonDark = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [saffronDarker, saffronActionDark],
  );

  static const LinearGradient obsidianGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0D0F14), Color(0xFF171A22)],
  );

  static List<BoxShadow> softShadow = [
    BoxShadow(color: ink.withValues(alpha: 0.06), blurRadius: 16, offset: const Offset(0, 6)),
  ];

  static const radius = 16.0;
  static const radiusLg = 20.0;

  static const _transitions = PageTransitionsTheme(
    builders: {
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
    },
  );

  /// Default theme helper preserved for tests and callers.
  static ThemeData theme() => lightTheme();

  static ThemeData lightTheme() => _buildTheme(VrColors.light);

  static ThemeData darkTheme() => _buildTheme(VrColors.dark);

  static ThemeData _buildTheme(VrColors c) {
    final brightness = c.isDark ? Brightness.dark : Brightness.light;
    final scheme = ColorScheme.fromSeed(
      seedColor: c.actionAccent,
      primary: c.actionAccent,
      onPrimary: Colors.white,
      secondary: c.accent,
      onSecondary: c.onAccent,
      surface: c.card,
      onSurface: c.ink,
      error: c.danger,
      brightness: brightness,
    );
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: font,
      pageTransitionsTheme: _transitions,
    );
    final text = base.textTheme
        .apply(bodyColor: c.ink, displayColor: c.ink)
        .copyWith(
          headlineLarge: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: c.ink, height: 1.18, letterSpacing: -0.5),
          headlineMedium: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: c.ink, height: 1.22, letterSpacing: -0.4),
          headlineSmall: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: c.ink, height: 1.28, letterSpacing: -0.3),
          titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.ink, letterSpacing: -0.2),
          titleMedium: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.ink),
          titleSmall: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.ink),
          bodyLarge: TextStyle(fontSize: 15, color: c.ink, height: 1.5),
          bodyMedium: TextStyle(fontSize: 14, color: c.inkSoft, height: 1.5),
          bodySmall: TextStyle(fontSize: 12, color: c.muted, height: 1.4),
          labelLarge: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        )
        .apply(fontFamily: font);
    final pill = RoundedRectangleBorder(borderRadius: BorderRadius.circular(28));
    return base.copyWith(
      scaffoldBackgroundColor: c.page,
      textTheme: text,
      extensions: [c],
      appBarTheme: AppBarTheme(
        backgroundColor: c.card,
        foregroundColor: c.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: true,
        titleTextStyle: TextStyle(fontFamily: font, fontSize: 17, fontWeight: FontWeight.w700, color: c.ink, letterSpacing: -0.2),
        systemOverlayStyle: c.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.action,
          foregroundColor: Colors.white,
          disabledBackgroundColor: c.accentLine,
          disabledForegroundColor: c.faint,
          elevation: 0,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: pill,
          textStyle: const TextStyle(fontFamily: font, fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.action,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 50),
          shape: pill,
          textStyle: const TextStyle(fontFamily: font, fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.ink,
          minimumSize: const Size(64, 48),
          side: BorderSide(color: c.line, width: 1.2),
          shape: pill,
          textStyle: const TextStyle(fontFamily: font, fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.actionAccent,
          textStyle: const TextStyle(fontFamily: font, fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        hintStyle: TextStyle(color: c.muted, fontSize: 14.5),
        labelStyle: TextStyle(color: c.muted, fontSize: 14),
        floatingLabelStyle: TextStyle(color: c.actionAccent, fontWeight: FontWeight.w600),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c.line)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c.line)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c.actionAccent, width: 1.5)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c.danger)),
        focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c.danger, width: 1.5)),
      ),
      cardTheme: CardThemeData(
        color: c.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: c.line.withValues(alpha: 0.85), width: 0.85)),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: c.card,
        selectedColor: c.accentSoft,
        side: BorderSide(color: c.line),
        labelStyle: TextStyle(fontFamily: font, fontSize: 12.5, color: c.inkSoft, fontWeight: FontWeight.w600),
        shape: const StadiumBorder(),
      ),
      dividerTheme: DividerThemeData(color: c.line.withValues(alpha: 0.7), thickness: 0.85, space: 1),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.page,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: c.line,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        titleTextStyle: TextStyle(fontFamily: font, fontSize: 18, fontWeight: FontWeight.w700, color: c.ink),
        contentTextStyle: TextStyle(fontFamily: font, fontSize: 14, color: c.inkSoft, height: 1.45),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF12141B),
        contentTextStyle: const TextStyle(fontFamily: font, color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(color: saffronLight.withValues(alpha: 0.30), width: 0.85),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => Colors.white),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.actionAccent : c.accentTile),
        trackOutlineColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.transparent : c.line),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: c.accent),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.card,
        surfaceTintColor: Colors.transparent,
        indicatorColor: c.accentTile,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
              fontFamily: font,
              fontSize: 10.5,
              fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w600,
              color: s.contains(WidgetState.selected) ? (c.isDark ? c.actionAccent : const Color(0xFF14171F)) : c.inkSoft,
            )),
        iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
              color: s.contains(WidgetState.selected) ? (c.isDark ? c.actionAccent : const Color(0xFF14171F)) : c.inkSoft,
              size: 22,
            )),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: c.actionAccent,
        unselectedLabelColor: c.muted,
        indicatorColor: c.actionAccent,
        labelStyle: const TextStyle(fontFamily: font, fontSize: 14, fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(fontFamily: font, fontSize: 14, fontWeight: FontWeight.w500),
      ),
    );
  }
}

/// Theme-adaptive Gallery White, Obsidian & Burnished Saffron Gold semantic tokens.
@immutable
class VrColors extends ThemeExtension<VrColors> {
  final bool isDark;
  final Color page;
  final Color card;
  final Color elevated;
  final Color surface;
  final Color line;
  final Color ink;
  final Color inkSoft;
  final Color muted;
  final Color faint;
  final Color accent;
  final Color accentDeep;
  final Color action;
  final Color actionDeep;
  final Color actionAccent;
  final Color lilac;
  final Color deal;
  final Color studioWell;
  final Color accentSoft;
  final Color accentTile;
  final Color accentLine;
  final Color onAccent;
  final Color success;
  final Color successBg;
  final Color warning;
  final Color warningBg;
  final Color danger;
  final Color dangerBg;
  final Color info;
  final Color infoBg;
  final Color shimmerBase;
  final Color shimmerHighlight;

  const VrColors({
    required this.isDark,
    required this.page,
    required this.card,
    required this.elevated,
    required this.surface,
    required this.line,
    required this.ink,
    required this.inkSoft,
    required this.muted,
    required this.faint,
    required this.accent,
    required this.accentDeep,
    required this.action,
    required this.actionDeep,
    required this.actionAccent,
    required this.lilac,
    required this.deal,
    required this.studioWell,
    required this.accentSoft,
    required this.accentTile,
    required this.accentLine,
    required this.onAccent,
    required this.success,
    required this.successBg,
    required this.warning,
    required this.warningBg,
    required this.danger,
    required this.dangerBg,
    required this.info,
    required this.infoBg,
    required this.shimmerBase,
    required this.shimmerHighlight,
  });

  static const light = VrColors(
    isDark: false,
    page: Brand.page,
    card: Brand.card,
    elevated: Colors.white,
    surface: Brand.surfaceSoft,
    line: Brand.line,
    ink: Brand.ink,
    inkSoft: Brand.inkSoft,
    muted: Brand.muted,
    faint: Brand.faint,
    accent: Brand.saffron,
    accentDeep: Brand.saffronDeep,
    action: Brand.obsidianAction,
    actionDeep: Brand.obsidianActionDeep,
    actionAccent: Brand.saffronAction,
    lilac: Brand.lilacStone,
    deal: Brand.deal,
    studioWell: Brand.studioLight,
    accentSoft: Brand.stone,
    accentTile: Brand.stoneTile,
    accentLine: Brand.stoneLine,
    onAccent: Colors.white,
    success: Brand.success,
    successBg: Brand.successBg,
    warning: Brand.warning,
    warningBg: Brand.warningBg,
    danger: Brand.danger,
    dangerBg: Brand.dangerBg,
    info: Brand.info,
    infoBg: Brand.infoBg,
    shimmerBase: Color(0xFFE9E7E0),
    shimmerHighlight: Color(0xFFFAF9F6),
  );

  static const dark = VrColors(
    isDark: true,
    page: Brand.obsidianPage,
    card: Brand.obsidianElevated,
    elevated: Brand.obsidianSoft,
    surface: Brand.obsidianSurface,
    line: Brand.obsidianLine,
    ink: Color(0xFFF5F5F7),
    inkSoft: Color(0xFFC9CDD6),
    muted: Color(0xFF949AA8),
    faint: Color(0xFF686E7C),
    accent: Brand.saffronBright,
    accentDeep: Brand.saffronChampagne,
    action: Brand.saffronActionDark,
    actionDeep: Brand.saffronDarker,
    actionAccent: Brand.saffronLight,
    lilac: Brand.lilacStoneDark,
    deal: Brand.dealDark,
    studioWell: Brand.studioDark,
    accentSoft: Brand.obsidianSoft,
    accentTile: Brand.obsidianTile,
    accentLine: Brand.saffronDarkLine,
    onAccent: Brand.obsidian,
    success: Brand.successDark,
    successBg: Brand.successDarkBg,
    warning: Brand.warningDark,
    warningBg: Brand.warningDarkBg,
    danger: Brand.dangerDark,
    dangerBg: Brand.dangerDarkBg,
    info: Brand.infoDark,
    infoBg: Brand.infoDarkBg,
    shimmerBase: Color(0xFF1A1D25),
    shimmerHighlight: Color(0xFF282C37),
  );

  @override
  VrColors copyWith({
    bool? isDark,
    Color? page,
    Color? card,
    Color? elevated,
    Color? surface,
    Color? line,
    Color? ink,
    Color? inkSoft,
    Color? muted,
    Color? faint,
    Color? accent,
    Color? accentDeep,
    Color? action,
    Color? actionDeep,
    Color? actionAccent,
    Color? lilac,
    Color? deal,
    Color? studioWell,
    Color? accentSoft,
    Color? accentTile,
    Color? accentLine,
    Color? onAccent,
    Color? success,
    Color? successBg,
    Color? warning,
    Color? warningBg,
    Color? danger,
    Color? dangerBg,
    Color? info,
    Color? infoBg,
    Color? shimmerBase,
    Color? shimmerHighlight,
  }) =>
      VrColors(
        isDark: isDark ?? this.isDark,
        page: page ?? this.page,
        card: card ?? this.card,
        elevated: elevated ?? this.elevated,
        surface: surface ?? this.surface,
        line: line ?? this.line,
        ink: ink ?? this.ink,
        inkSoft: inkSoft ?? this.inkSoft,
        muted: muted ?? this.muted,
        faint: faint ?? this.faint,
        accent: accent ?? this.accent,
        accentDeep: accentDeep ?? this.accentDeep,
        action: action ?? this.action,
        actionDeep: actionDeep ?? this.actionDeep,
        actionAccent: actionAccent ?? this.actionAccent,
        lilac: lilac ?? this.lilac,
        deal: deal ?? this.deal,
        studioWell: studioWell ?? this.studioWell,
        accentSoft: accentSoft ?? this.accentSoft,
        accentTile: accentTile ?? this.accentTile,
        accentLine: accentLine ?? this.accentLine,
        onAccent: onAccent ?? this.onAccent,
        success: success ?? this.success,
        successBg: successBg ?? this.successBg,
        warning: warning ?? this.warning,
        warningBg: warningBg ?? this.warningBg,
        danger: danger ?? this.danger,
        dangerBg: dangerBg ?? this.dangerBg,
        info: info ?? this.info,
        infoBg: infoBg ?? this.infoBg,
        shimmerBase: shimmerBase ?? this.shimmerBase,
        shimmerHighlight: shimmerHighlight ?? this.shimmerHighlight,
      );

  @override
  VrColors lerp(ThemeExtension<VrColors>? other, double t) {
    if (other is! VrColors) return this;
    return VrColors(
      isDark: t < 0.5 ? isDark : other.isDark,
      page: Color.lerp(page, other.page, t)!,
      card: Color.lerp(card, other.card, t)!,
      elevated: Color.lerp(elevated, other.elevated, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      line: Color.lerp(line, other.line, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkSoft: Color.lerp(inkSoft, other.inkSoft, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      faint: Color.lerp(faint, other.faint, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentDeep: Color.lerp(accentDeep, other.accentDeep, t)!,
      action: Color.lerp(action, other.action, t)!,
      actionDeep: Color.lerp(actionDeep, other.actionDeep, t)!,
      actionAccent: Color.lerp(actionAccent, other.actionAccent, t)!,
      lilac: Color.lerp(lilac, other.lilac, t)!,
      deal: Color.lerp(deal, other.deal, t)!,
      studioWell: Color.lerp(studioWell, other.studioWell, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      accentTile: Color.lerp(accentTile, other.accentTile, t)!,
      accentLine: Color.lerp(accentLine, other.accentLine, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      success: Color.lerp(success, other.success, t)!,
      successBg: Color.lerp(successBg, other.successBg, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningBg: Color.lerp(warningBg, other.warningBg, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerBg: Color.lerp(dangerBg, other.dangerBg, t)!,
      info: Color.lerp(info, other.info, t)!,
      infoBg: Color.lerp(infoBg, other.infoBg, t)!,
      shimmerBase: Color.lerp(shimmerBase, other.shimmerBase, t)!,
      shimmerHighlight: Color.lerp(shimmerHighlight, other.shimmerHighlight, t)!,
    );
  }
}

extension VrThemeContext on BuildContext {
  VrColors get vr => Theme.of(this).extension<VrColors>() ?? VrColors.light;
}
