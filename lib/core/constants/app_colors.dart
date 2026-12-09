import 'package:flutter/material.dart';

import '../theme/brand.dart';

/// Legacy colour names mapped onto the Obsidian & Golden Saffron [Brand]
/// palette. Prefer `context.vr` for theme-aware light/dark widgets.
class AppColors {
  AppColors._();

  static const Color primary = Brand.saffron;
  static const Color dark = Brand.obsidian;
  static const Color blue = Brand.saffronDeep;
  static const Color background = Colors.white;
  static const Color surface = Brand.page;
  static const Color fill = Brand.saffronMist;
  static const Color border = Brand.line;
  static const Color textDark = Brand.ink;
  static const Color textGrey = Brand.muted;
  static const Color error = Brand.danger;
  static const Color success = Brand.success;
  static const Color deal = Brand.deal;
}
