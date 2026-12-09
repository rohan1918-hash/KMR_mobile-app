import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../network/api_error.dart';
import '../theme/brand.dart';
import 'pixel_buddies.dart';

final _rupee = NumberFormat('#,##,##0', 'en_IN');
final _rupeeExact = NumberFormat('#,##,##0.00', 'en_IN');

/// "#3B82F6" → Color, or null when missing or malformed.
Color? hexColor(String? hex) {
  if (hex == null) return null;
  final h = hex.replaceAll('#', '').trim();
  if (h.length != 6) return null;
  final v = int.tryParse(h, radix: 16);
  return v == null ? null : Color(0xFF000000 | v);
}

/// ₹1,299 (or ₹1,299.50 when there are paise).
String rupees(num v) {
  final r = v.toDouble();
  return r == r.roundToDouble() ? '₹${_rupee.format(r.round())}' : '₹${_rupeeExact.format(r)}';
}

/// Ambient gradient glow matching iOS `AmbientMeshBackdrop`.
enum AmbientMeshStyle { groceryGlow, foodNight }

class AmbientMeshBackdrop extends StatelessWidget {
  final AmbientMeshStyle style;
  final Widget? child;
  const AmbientMeshBackdrop({super.key, this.style = AmbientMeshStyle.groceryGlow, this.child});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final colors = switch (style) {
      AmbientMeshStyle.foodNight => const [Color(0xFF0E0F14), Color(0xFF1D1615), Color(0xFF3C2117)],
      AmbientMeshStyle.groceryGlow => c.isDark
          ? [const Color(0xFF0D0F14), const Color(0xFF161922), const Color(0xFF211C15)]
          : [const Color(0xFFECE8DC), const Color(0xFFF7F5EF), const Color(0xFFF4EBD9)],
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: child,
    );
  }
}

/// Crisp geometric monogram + "ValleyRush" non-italic wordmark from `ValleyRush_Ios`.
class VrLogo extends StatelessWidget {
  final double height;
  final bool? onDark;
  final bool showWordmark;
  const VrLogo({super.key, this.height = 28, this.onDark, this.showWordmark = true});

  @override
  Widget build(BuildContext context) {
    final dark = onDark ?? context.vr.isDark;
    final mark = Image.asset(
      dark ? 'assets/branding/vr_mark_white.png' : 'assets/branding/vr_mark.png',
      height: height,
      fit: BoxFit.contain,
      semanticLabel: 'Valley Rush',
    );
    if (!showWordmark) return mark;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      mark,
      SizedBox(width: height * 0.28),
      BrandWordmark(size: height * 0.72, onDark: dark),
    ]);
  }
}

class BrandWordmark extends StatelessWidget {
  final double size;
  final bool? onDark;
  const BrandWordmark({super.key, this.size = 20, this.onDark});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final dark = onDark ?? c.isDark;
    final style = TextStyle(
      fontFamily: Brand.font,
      fontSize: size,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.4,
      height: 1,
    );
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: 'Valley', style: style.copyWith(color: dark ? Colors.white : c.ink)),
        TextSpan(text: 'Rush', style: style.copyWith(color: dark ? Brand.saffronLight : c.accent)),
      ]),
      semanticsLabel: 'Valley Rush',
    );
  }
}

/// iOS-parity primary pill CTA: Deep Obsidian in Light mode, Burnished Saffron Gold in Dark mode.
class GradientButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? trailingIcon;
  final IconData? leadingIcon;
  final bool loading;
  final double height;
  final bool expand;
  final Gradient? gradient;
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.trailingIcon,
    this.leadingIcon,
    this.loading = false,
    this.height = 52,
    this.expand = true,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final enabled = onPressed != null && !loading;
    const fg = Colors.white;
    return Opacity(
      opacity: enabled ? 1 : 0.56,
      child: Container(
        height: height,
        width: expand ? double.infinity : null,
        decoration: BoxDecoration(
          gradient: enabled ? (gradient ?? (c.isDark ? Brand.buttonDark : Brand.button)) : null,
          color: enabled ? null : c.accentLine,
          borderRadius: BorderRadius.circular(height / 2),
          boxShadow: enabled
              ? [BoxShadow(color: c.actionDeep.withValues(alpha: c.isDark ? 0.28 : 0.18), blurRadius: 10, offset: const Offset(0, 5))]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(height / 2),
            onTap: enabled ? onPressed : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (loading)
                    const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.3, color: fg))
                  else ...[
                    if (leadingIcon != null) ...[
                      Icon(leadingIcon, color: fg, size: 17),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: -0.1)),
                    ),
                    if (trailingIcon != null) ...[
                      const SizedBox(width: 8),
                      Icon(trailingIcon, color: fg, size: 16),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// High-contrast Obsidian pill button matching secondary iOS CTAs.
class ObsidianButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final bool loading;
  final double height;
  final bool expand;
  const ObsidianButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.leadingIcon,
    this.trailingIcon,
    this.loading = false,
    this.height = 50,
    this.expand = true,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final enabled = onPressed != null && !loading;
    final bg = c.isDark ? c.surface : Brand.obsidianAction;
    return Opacity(
      opacity: enabled ? 1 : 0.56,
      child: Container(
        height: height,
        width: expand ? double.infinity : null,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(height / 2),
          border: Border.all(color: c.isDark ? c.line : Colors.transparent),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(height / 2),
            onTap: enabled ? onPressed : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Row(
                mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (loading)
                    const SizedBox(width: 19, height: 19, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                  else ...[
                    if (leadingIcon != null) ...[
                      Icon(leadingIcon, color: Colors.white, size: 18),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
                    ),
                    if (trailingIcon != null) ...[
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_rounded, color: Brand.saffronLight, size: 18),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Interactive 1:1 iOS `SlideToAddCartControl`: slide right or tap to add to cart.
class SlideToAddCartControl extends StatefulWidget {
  final bool isAvailable;
  final bool isProcessing;
  final bool alreadyInCart;
  final Future<bool> Function() onSlideComplete;
  final double height;
  final Gradient? fillGradient;
  final String? idleLabel;
  final String? inCartLabel;

  const SlideToAddCartControl({
    super.key,
    required this.isAvailable,
    this.isProcessing = false,
    this.alreadyInCart = false,
    required this.onSlideComplete,
    this.height = 56,
    this.fillGradient,
    this.idleLabel,
    this.inCartLabel,
  });

  @override
  State<SlideToAddCartControl> createState() => _SlideToAddCartControlState();
}

class _SlideToAddCartControlState extends State<SlideToAddCartControl> {
  static const double _threshold = 0.72;
  double _progress = 0;
  bool _isPressing = false;
  bool _isDragging = false;
  bool _isSubmitting = false;
  bool _didSucceed = false;
  bool _pastThresholdHaptic = false;

  String get _title {
    if (_didSucceed) return 'Added to cart';
    if (widget.isProcessing || _isSubmitting) return 'Adding to cart…';
    if (!widget.isAvailable) return 'Out of stock';
    if (widget.alreadyInCart) return widget.inCartLabel ?? 'Slide or tap to add another';
    return widget.idleLabel ?? 'Slide or tap to add to cart';
  }

  Future<void> _completeSlide() async {
    if (!widget.isAvailable || widget.isProcessing || _isSubmitting) return;
    setState(() {
      _isSubmitting = true;
      _progress = 1.0;
      _isDragging = false;
      _isPressing = false;
      _pastThresholdHaptic = false;
    });
    HapticFeedback.lightImpact();

    var success = false;
    try {
      success = await widget.onSlideComplete();
    } catch (_) {
      success = false;
    }
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (success) {
      HapticFeedback.mediumImpact();
      setState(() => _didSucceed = true);
      await Future<void>.delayed(const Duration(milliseconds: 650));
      if (!mounted) return;
    }
    setState(() {
      _didSucceed = false;
      _progress = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final dark = c.isDark;
    final busy = widget.isProcessing || _isSubmitting;
    final enabled = widget.isAvailable && !busy;
    final fill = widget.fillGradient ?? (dark ? Brand.buttonDark : Brand.button);
    final h = widget.height;

    return Opacity(
      opacity: widget.isAvailable ? 1 : 0.62,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: widget.isAvailable ? _title : 'Out of stock',
        hint: widget.isAvailable ? 'Swipe right or tap to add this item to your cart.' : 'This product is currently out of stock.',
        child: SizedBox(
          height: h,
          child: LayoutBuilder(builder: (context, constraints) {
            final maxWidth = constraints.maxWidth.isFinite ? constraints.maxWidth : 280.0;
            final knobW = (_isDragging || _isPressing) ? h + 10 : h;
            final travel = (maxWidth - knobW - 8).clamp(1.0, maxWidth);
            final fillWidth = (knobW + _progress * travel + 4).clamp(knobW + 4, maxWidth);
            final isPast = _isDragging && _progress >= _threshold;
            final promptOpacity = (_didSucceed || busy || isPast) ? 1.0 : (1.0 - _progress * 2.2).clamp(0.0, 1.0);
            final whiteText = isPast || _didSucceed || _isSubmitting || _progress > 0.55;
            final glyphColor = (_progress > 0.4 || _didSucceed || dark) ? const Color(0xFFF2BC5E) : const Color(0xFF151821);

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: enabled ? _completeSlide : null,
              onHorizontalDragStart: !enabled
                  ? null
                  : (_) => setState(() {
                        _isPressing = true;
                        _isDragging = true;
                      }),
              onHorizontalDragUpdate: !enabled
                  ? null
                  : (details) {
                      final next = (_progress + details.delta.dx / travel).clamp(0.0, 1.0);
                      if (next >= _threshold && !_pastThresholdHaptic) {
                        _pastThresholdHaptic = true;
                        HapticFeedback.mediumImpact();
                      } else if (next < _threshold) {
                        _pastThresholdHaptic = false;
                      }
                      setState(() => _progress = next);
                    },
              onHorizontalDragEnd: !enabled
                  ? null
                  : (_) {
                      final shouldComplete = _progress >= _threshold;
                      setState(() {
                        _isPressing = false;
                        _isDragging = false;
                        _pastThresholdHaptic = false;
                      });
                      if (shouldComplete) {
                        _completeSlide();
                      } else {
                        setState(() => _progress = 0);
                      }
                    },
              onHorizontalDragCancel: !enabled
                  ? null
                  : () => setState(() {
                        _isPressing = false;
                        _isDragging = false;
                        _pastThresholdHaptic = false;
                        _progress = 0;
                      }),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: dark ? [c.accentTile, c.page] : [c.accentTile, c.surface],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(h / 2),
                  border: Border.all(
                    color: dark ? Colors.white.withValues(alpha: 0.16) : Brand.stoneLine,
                    width: 1,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    if (_progress > 0.01 || _didSucceed || _isSubmitting)
                      AnimatedContainer(
                        duration: _isDragging ? Duration.zero : const Duration(milliseconds: 200),
                        curve: Curves.easeOutCubic,
                        width: fillWidth,
                        height: h,
                        decoration: BoxDecoration(
                          gradient: fill,
                          borderRadius: BorderRadius.circular(h / 2),
                        ),
                      ),
                    Positioned.fill(
                      child: Padding(
                        padding: EdgeInsets.only(left: _didSucceed ? 12 : 42, right: 14),
                        child: Opacity(
                          opacity: promptOpacity,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (_didSucceed) ...[
                                const PixelBuddyView(kind: PixelBuddyKind.cartBuddy, size: 22, interactive: false),
                                const SizedBox(width: 8),
                              ],
                              Flexible(
                                child: Text(
                                  isPast ? 'Release to add!' : _title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: h <= 42 ? 12.5 : 14,
                                    fontWeight: FontWeight.w600,
                                    color: whiteText ? Colors.white : c.inkSoft,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    AnimatedPositioned(
                      duration: _isDragging ? Duration.zero : const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      left: 4 + _progress * travel,
                      top: 4,
                      bottom: 4,
                      width: knobW,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        decoration: BoxDecoration(
                          color: dark
                              ? const Color(0xFF1B1F29).withValues(alpha: _isDragging ? 0.55 : 0.85)
                              : Colors.white.withValues(alpha: _isDragging ? 0.78 : 0.94),
                          borderRadius: BorderRadius.circular(h / 2),
                          border: Border.all(
                            color: dark
                                ? Colors.white.withValues(alpha: _isDragging || _isPressing ? 0.45 : 0.24)
                                : Colors.white,
                            width: _isDragging || _isPressing ? 1.2 : 0.9,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: dark ? 0.34 : (_isDragging || _isPressing ? 0.22 : 0.12)),
                              blurRadius: _isDragging ? 9 : 5,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: busy
                            ? SizedBox(
                                width: 17,
                                height: 17,
                                child: CircularProgressIndicator(strokeWidth: 2, color: c.actionAccent),
                              )
                            : Icon(
                                _didSucceed ? Icons.check_rounded : Icons.arrow_forward_rounded,
                                size: h <= 42 ? 16 : 18,
                                color: glyphColor,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

/// Interactive iOS-style frosted Liquid Glass capsule surface (floating bars, search, pills).
class LiquidGlassSurface extends StatelessWidget {
  final Widget child;
  final double radius;
  final bool capsule;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final bool darkOverlay;
  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.radius = 20,
    this.capsule = false,
    this.padding,
    this.margin,
    this.darkOverlay = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final br = BorderRadius.circular(capsule ? 999 : radius);
    final fill = darkOverlay
        ? Colors.white.withValues(alpha: 0.14)
        : (c.isDark ? c.card.withValues(alpha: 0.84) : Colors.white.withValues(alpha: 0.82));
    final border = darkOverlay
        ? Colors.white.withValues(alpha: 0.28)
        : (c.isDark ? Colors.white.withValues(alpha: 0.14) : Colors.white.withValues(alpha: 0.90));
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: br,
        boxShadow: [
          BoxShadow(
            color: (c.isDark || darkOverlay ? Colors.black : Brand.ink).withValues(alpha: c.isDark ? 0.34 : 0.08),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: br,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: br,
              border: Border.all(color: border, width: 0.9),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Interactive 3-way Liquid Glass segmented selector matching `AppearanceGlassPicker`.
class AppearanceGlassPicker extends StatelessWidget {
  final ThemeMode mode;
  final ValueChanged<ThemeMode> onChanged;
  const AppearanceGlassPicker({super.key, required this.mode, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    const entries = [
      (ThemeMode.system, 'System', Icons.contrast_rounded),
      (ThemeMode.light, 'Light', Icons.wb_sunny_rounded),
      (ThemeMode.dark, 'Dark', Icons.nights_stay_rounded),
    ];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.accentTile,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.line.withValues(alpha: 0.75), width: 0.8),
      ),
      child: Row(
        children: [
          for (final item in entries)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(item.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  height: 34,
                  decoration: BoxDecoration(
                    color: mode == item.$1 ? (c.isDark ? c.card : Colors.white) : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                    border: mode == item.$1
                        ? Border.all(
                            color: c.isDark ? Brand.saffronLight.withValues(alpha: 0.34) : c.line,
                            width: 0.85,
                          )
                        : null,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        item.$3,
                        size: 13,
                        color: mode == item.$1
                            ? (c.isDark ? Brand.saffronLight : Brand.obsidianAction)
                            : c.muted,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        item.$2,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: mode == item.$1 ? FontWeight.w700 : FontWeight.w500,
                          color: mode == item.$1
                              ? (c.isDark ? Brand.saffronLight : Brand.obsidianAction)
                              : c.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Stone/Obsidian rounded quick-action tile with burnished saffron glyph.
class IconTile extends StatelessWidget {
  final IconData? icon;
  final Widget? child;
  final String label;
  final VoidCallback? onTap;
  final double size;
  final int? badge;
  final Color? tint;
  final int labelLines;
  const IconTile({
    super.key,
    this.icon,
    this.child,
    required this.label,
    this.onTap,
    this.size = 58,
    this.badge,
    this.tint,
    this.labelLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    final vr = context.vr;
    final c = tint ?? vr.actionAccent;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Stack(clipBehavior: Clip.none, children: [
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: tint == null ? vr.accentTile : c.withValues(alpha: vr.isDark ? 0.16 : 0.10),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: vr.line.withValues(alpha: 0.85), width: 0.85),
              ),
              alignment: Alignment.center,
              child: child ?? Icon(icon, color: c, size: size * 0.42),
            ),
            if (badge != null && badge! > 0) Positioned(right: -4, top: -4, child: CountBadge(count: badge!)),
          ]),
          const SizedBox(height: 7),
          SizedBox(
            width: size + 16,
            child: Text(label,
                maxLines: labelLines,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: vr.inkSoft, height: 1.2)),
          ),
        ]),
      ),
    );
  }
}

class CountBadge extends StatelessWidget {
  final int count;
  const CountBadge({super.key, required this.count});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Container(
      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: c.accent,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: c.card, width: 1.5),
      ),
      alignment: Alignment.center,
      child: Text(count > 99 ? '99+' : '$count',
          style: TextStyle(color: c.isDark ? Brand.obsidian : Colors.white, fontSize: 10, fontWeight: FontWeight.w700, height: 1.1)),
    );
  }
}

/// "Trending now ............ [See all >]" matching iOS `SectionHeaderView`.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final VoidCallback? onSeeAll;
  final EdgeInsets padding;
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.onSeeAll,
    this.padding = const EdgeInsets.fromLTRB(16, 18, 16, 10),
  });

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Padding(
      padding: padding,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 17.5, fontWeight: FontWeight.w700, color: c.ink, height: 1.2, letterSpacing: -0.25)),
          ),
          if (onSeeAll != null)
            Material(
              color: c.accentSoft,
              borderRadius: BorderRadius.circular(999),
              child: InkWell(
                onTap: onSeeAll,
                borderRadius: BorderRadius.circular(999),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('See all', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.actionAccent)),
                    const SizedBox(width: 3),
                    Icon(Icons.chevron_right_rounded, size: 15, color: c.actionAccent),
                  ]),
                ),
              ),
            ),
        ]),
        if (subtitle != null && subtitle!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(subtitle!, style: TextStyle(fontSize: 12, color: c.muted)),
          ),
      ]),
    );
  }
}

/// Crisp Gallery card matching iOS `LiquidGlassCard` (120Hz zero-shadow hairline frame).
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets? margin;
  final VoidCallback? onTap;
  final Color? color;
  final double? radius;
  final bool shadow;
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.onTap,
    this.color,
    this.radius,
    this.shadow = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final r = radius ?? 18.0;
    final content = Padding(padding: padding, child: child);
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: color ?? c.card,
        borderRadius: BorderRadius.circular(r),
        border: Border.all(
          color: c.isDark ? Colors.white.withValues(alpha: 0.10) : c.line.withValues(alpha: 0.85),
          width: 0.85,
        ),
        boxShadow: shadow && !c.isDark ? Brand.softShadow : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(r),
        clipBehavior: Clip.antiAlias,
        child: onTap == null ? content : InkWell(borderRadius: BorderRadius.circular(r), onTap: onTap, child: content),
      ),
    );
  }
}

/// Small rounded capsule status label matching iOS `StatusPill`.
class StatusPill extends StatelessWidget {
  final String label;
  final Color fg;
  final Color bg;
  final IconData? icon;
  const StatusPill({super.key, required this.label, required this.fg, required this.bg, this.icon});

  factory StatusPill.forOrder(String status) {
    final (label, fg, bg) = switch (status) {
      'PLACED' => ('Placed', Brand.info, Brand.infoBg),
      'CONFIRMED' => ('Confirmed', Brand.saffronDeep, Brand.stoneTile),
      'SHIPPED' => ('Packed', Brand.saffronDeep, Brand.stoneTile),
      'OUT_FOR_DELIVERY' => ('On the way', Brand.warning, Brand.warningBg),
      'DELIVERED' => ('Delivered', Brand.success, Brand.successBg),
      'CANCELLED' => ('Cancelled', Brand.danger, Brand.dangerBg),
      _ => (status, Brand.muted, Brand.surfaceSoft),
    };
    return StatusPill(label: label, fg: fg, bg: bg);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final effectiveBg = c.isDark ? fg.withValues(alpha: 0.16) : bg;
    final effectiveFg = c.isDark && fg == Brand.saffronDeep ? Brand.saffronChampagne : fg;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: effectiveBg,
        borderRadius: BorderRadius.circular(999),
        border: c.isDark ? Border.all(color: effectiveFg.withValues(alpha: 0.25), width: 0.8) : null,
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 12, color: effectiveFg), const SizedBox(width: 4)],
        Text(label, style: TextStyle(color: effectiveFg, fontSize: 11, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class ErrorView extends StatelessWidget {
  final Object error;
  final String title;
  final VoidCallback onRetry;
  const ErrorView({super.key, required this.error, required this.title, required this.onRetry});

  @override
  Widget build(BuildContext context) => EmptyState(
        icon: isOffline(error) ? Icons.wifi_off_rounded : Icons.error_outline_rounded,
        title: isOffline(error) ? "You're offline" : title,
        message: apiMessage(error),
        actionLabel: 'Retry',
        onAction: onRetry,
        isError: true,
      );
}

/// iOS-parity `EmptyStateView` featuring interactive 16×16 Pixel Buddies where appropriate.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isError;
  final PixelBuddyKind? buddy;
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.isError = false,
    this.buddy,
  });

  PixelBuddyKind? _resolvedBuddy() {
    if (buddy != null) return buddy;
    if (isError) return null;
    if (icon == Icons.shopping_cart_outlined || icon == Icons.shopping_bag_outlined) {
      return PixelBuddyKind.cartBuddy;
    }
    if (icon == Icons.restaurant_rounded || icon == Icons.restaurant_menu_rounded || icon == Icons.fastfood_outlined) {
      return PixelBuddyKind.pizzaBuddy;
    }
    if (icon == Icons.search_rounded ||
        icon == Icons.search_off_rounded ||
        icon == Icons.receipt_long_rounded ||
        icon == Icons.favorite_border_rounded ||
        icon == Icons.notifications_none_rounded) {
      return PixelBuddyKind.searchBuddy;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final resolved = _resolvedBuddy();
    final iconBg = isError ? c.dangerBg : c.accentTile;
    final iconFg = isError ? c.danger : c.accent;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 86,
              height: 86,
              decoration: BoxDecoration(
                color: iconBg,
                shape: BoxShape.circle,
                border: Border.all(color: isError ? c.danger.withValues(alpha: 0.25) : c.line),
              ),
              alignment: Alignment.center,
              child: resolved != null
                  ? PixelBuddyView(kind: resolved, size: 52)
                  : Icon(icon, size: 36, color: iconFg),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.ink, letterSpacing: -0.2),
            ),
            if (message != null && message!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(message!, textAlign: TextAlign.center, style: TextStyle(fontSize: 13.5, color: c.muted, height: 1.48)),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 20),
              GradientButton(label: actionLabel!, onPressed: onAction, expand: false),
            ],
          ]),
        ),
      ),
    );
  }
}

class SuccessState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  const SuccessState({
    super.key,
    this.icon = Icons.check_circle_rounded,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: c.successBg,
                shape: BoxShape.circle,
                border: Border.all(color: c.success.withValues(alpha: 0.28)),
              ),
              child: Icon(icon, size: 42, color: c.success),
            ),
            const SizedBox(height: 18),
            Text(title, textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.ink)),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(message!, textAlign: TextAlign.center, style: TextStyle(fontSize: 13.5, color: c.muted, height: 1.48)),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 22),
              GradientButton(label: actionLabel!, onPressed: onAction, expand: false),
            ],
          ]),
        ),
      ),
    );
  }
}

/// Inline rounded notice matching iOS `NoticeBox` (`radius: 14`).
class NoticeBox extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color fg;
  final Color bg;
  const NoticeBox({super.key, required this.text, this.icon = Icons.info_outline_rounded, this.fg = Brand.violetDeep, this.bg = Brand.stone});

  @override
  Widget build(BuildContext context) {
    final dark = context.vr.isDark;
    final effectiveFg = dark && fg == Brand.violetDeep ? Brand.saffronChampagne : fg;
    final effectiveBg = dark ? effectiveFg.withValues(alpha: 0.14) : bg;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: effectiveBg.withValues(alpha: 0.90),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: effectiveFg.withValues(alpha: 0.22), width: 1),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 17, color: effectiveFg),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: TextStyle(fontSize: 13, color: effectiveFg, height: 1.42))),
      ]),
    );
  }
}

/// Floating Obsidian Toast Capsule matching iOS `ToastBanner`.
void showSnack(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Row(children: [
        Icon(
          error ? Icons.error_rounded : Icons.check_circle_rounded,
          color: error ? const Color(0xFFFCA5A5) : const Color(0xFFF2BC5E),
          size: 18,
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(message)),
      ]),
    ));
}
