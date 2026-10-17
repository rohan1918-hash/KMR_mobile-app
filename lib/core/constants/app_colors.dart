import 'package:flutter/material.dart';

import '../theme/brand.dart';

/// Legacy colour names used across older screens, now mapped onto the Valley
/// Rush brand palette (see core/theme/brand.dart). Prefer [Brand] in new code.
class AppColors {
  AppColors._();

  static const Color primary    = Brand.violet;
  static const Color dark       = Brand.ink;
  static const Color blue       = Brand.violetDeep;   // links & accents
  static const Color background = Colors.white;
  static const Color surface    = Brand.page;
  static const Color fill       = Brand.lavender;      // light wells (images, chips)
  static const Color border     = Brand.line;
  static const Color textDark   = Brand.ink;
  static const Color textGrey   = Brand.muted;
  static const Color error      = Brand.danger;
  static const Color success    = Brand.success;
  static const Color deal       = Brand.deal;
}
