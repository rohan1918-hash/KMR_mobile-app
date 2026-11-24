import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../theme/brand.dart';
import '../network/api_error.dart';

final _rupee = NumberFormat('#,##,##0', 'en_IN');
final _rupeeExact = NumberFormat('#,##,##0.00', 'en_IN');

/// ₹1,299 (or ₹1,299.50 when there are paise).
/// "#3B82F6" → Color, or null when missing or malformed.
Color? hexColor(String? hex) {
  if (hex == null) return null;
  final h = hex.replaceAll('#', '').trim();
  if (h.length != 6) return null;
  final v = int.tryParse(h, radix: 16);
  return v == null ? null : Color(0xFF000000 | v);
}

String rupees(num v) {
  final r = v.toDouble();
  return r == r.roundToDouble() ? '₹${_rupee.format(r.round())}' : '₹${_rupeeExact.format(r)}';
}

/// VR monogram + "Valley Rush" wordmark, as in the brand artwork.
class VrLogo extends StatelessWidget {
  final double height;
  final bool onDark;
  final bool showWordmark;
  const VrLogo({super.key, this.height = 28, this.onDark = false, this.showWordmark = true});

  @override
  Widget build(BuildContext context) {
    final mark = Image.asset(
      onDark ? 'assets/branding/vr_mark_white.png' : 'assets/branding/vr_mark.png',
      height: height,
      fit: BoxFit.contain,
      semanticLabel: 'Valley Rush',
    );
    if (!showWordmark) return mark;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      mark,
      SizedBox(width: height * 0.22),
      BrandWordmark(size: height * 0.72, onDark: onDark),
    ]);
  }
}

class BrandWordmark extends StatelessWidget {
  final double size;
  final bool onDark;
  const BrandWordmark({super.key, this.size = 20, this.onDark = false});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: Brand.font,
      fontSize: size,
      fontWeight: FontWeight.w800,
      fontStyle: FontStyle.italic,
      letterSpacing: -0.4,
      height: 1,
    );
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: 'Valley ', style: style.copyWith(color: onDark ? Colors.white : Brand.ink)),
        TextSpan(text: 'Rush', style: style.copyWith(color: onDark ? Brand.lilac : Brand.violet)),
      ]),
      semanticsLabel: 'Valley Rush',
    );
  }
}

/// Pill call-to-action with the brand gradient, e.g. "Shop Now →".
class GradientButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? trailingIcon;
  final bool loading;
  final double height;
  final bool expand;
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.trailingIcon,
    this.loading = false,
    this.height = 52,
    this.expand = true,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: Container(
        height: height,
        width: expand ? double.infinity : null,
        decoration: BoxDecoration(
          gradient: Brand.button,
          borderRadius: BorderRadius.circular(height / 2),
          boxShadow: enabled
              ? [BoxShadow(color: Brand.violet.withValues(alpha: 0.18), blurRadius: 12, offset: const Offset(0, 3))]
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
                    const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                  else ...[
                    // Long labels shrink to one line on small phones instead of overflowing.
                    Flexible(
                      child: Text(label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                    ),
                    if (trailingIcon != null) ...[
                      const SizedBox(width: 10),
                      Icon(trailingIcon, color: Colors.white, size: 20),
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

/// Lavender rounded tile with a violet icon (category / quick action).
class IconTile extends StatelessWidget {
  final IconData? icon;
  final Widget? child;
  final String label;
  final VoidCallback? onTap;
  final double size;
  final int? badge;
  /// Tile colour (e.g. the category's colour); violet when not set.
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
    final c = tint ?? Brand.violet;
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
                color: tint == null ? Brand.lavenderTile : c.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: tint == null ? Brand.lavenderLine : c.withValues(alpha: 0.16)),
              ),
              alignment: Alignment.center,
              child: child ?? Icon(icon, color: c, size: size * 0.46),
            ),
            if (badge != null && badge! > 0)
              Positioned(right: -4, top: -4, child: CountBadge(count: badge!)),
          ]),
          const SizedBox(height: 7),
          SizedBox(
            width: size + 16,
            child: Text(label,
                maxLines: labelLines,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: Brand.inkSoft, height: 1.25)),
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
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: Brand.violet,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: Colors.white, width: 1.6),
        ),
        alignment: Alignment.center,
        child: Text(count > 99 ? '99+' : '$count',
            style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700, height: 1.1)),
      );
}

/// "Trending Now ............ See All →"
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
    this.padding = const EdgeInsets.fromLTRB(16, 22, 8, 12),
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: padding,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Brand.ink, height: 1.25)),
            ),
            if (onSeeAll != null)
              InkWell(
                onTap: onSeeAll,
                borderRadius: BorderRadius.circular(20),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('See all', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Brand.violet)),
                    SizedBox(width: 2),
                    Icon(Icons.chevron_right_rounded, size: 18, color: Brand.violet),
                  ]),
                ),
              ),
          ]),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Text(subtitle!, style: const TextStyle(fontSize: 12.5, color: Brand.muted)),
            ),
        ]),
      );
}

/// White rounded card with a hairline border.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets? margin;
  final VoidCallback? onTap;
  final Color? color;
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.margin, this.onTap, this.color});

  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: padding, child: child);
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: color ?? Brand.card,
        borderRadius: BorderRadius.circular(Brand.radius),
        border: Border.all(color: Brand.line),
      ),
      // A Material layer so list tiles inside the card show their tap ripple
      // (and don't trip Flutter's "ink splashes may be invisible" assertion).
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(Brand.radius),
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? content
            : InkWell(borderRadius: BorderRadius.circular(Brand.radius), onTap: onTap, child: content),
      ),
    );
  }
}

/// Small rounded status label, e.g. "Delivered", "Refund pending".
class StatusPill extends StatelessWidget {
  final String label;
  final Color fg;
  final Color bg;
  final IconData? icon;
  const StatusPill({super.key, required this.label, required this.fg, required this.bg, this.icon});

  factory StatusPill.forOrder(String status) {
    final (label, fg, bg) = switch (status) {
      'PLACED' => ('Placed', Brand.info, Brand.infoBg),
      'CONFIRMED' => ('Confirmed', Brand.violet, Brand.lavenderTile),
      'SHIPPED' => ('Packed', Brand.violetDeep, Brand.lavenderTile),
      'OUT_FOR_DELIVERY' => ('On the way', Brand.warning, Brand.warningBg),
      'DELIVERED' => ('Delivered', Brand.success, Brand.successBg),
      'CANCELLED' => ('Cancelled', Brand.danger, Brand.dangerBg),
      _ => (status, Brand.muted, Brand.line),
    };
    return StatusPill(label: label, fg: fg, bg: bg);
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 13, color: fg), const SizedBox(width: 4)],
          Text(label, style: TextStyle(color: fg, fontSize: 11.5, fontWeight: FontWeight.w600)),
        ]),
      );
}

/// Friendly empty / error state with an optional action.
/// A failed load: what went wrong (offline / the server's message) and Retry.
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
      );
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  const EmptyState({super.key, required this.icon, required this.title, this.message, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(color: Brand.lavenderTile, shape: BoxShape.circle),
              child: Icon(icon, size: 40, color: Brand.violet),
            ),
            const SizedBox(height: 18),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Brand.ink)),
            if (message != null) ...[
              const SizedBox(height: 6),
              Text(message!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13.5, color: Brand.muted, height: 1.45)),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 20),
              GradientButton(label: actionLabel!, onPressed: onAction, expand: false),
            ],
          ]),
        ),
      );
}

/// Inline coloured notice (info / warning / success / danger).
class NoticeBox extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color fg;
  final Color bg;
  const NoticeBox({super.key, required this.text, this.icon = Icons.info_outline_rounded, this.fg = Brand.info, this.bg = Brand.infoBg});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: TextStyle(fontSize: 13, color: fg, height: 1.4))),
        ]),
      );
}

void showSnack(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Row(children: [
        Icon(error ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
            color: error ? const Color(0xFFFCA5A5) : const Color(0xFFC4B5FD), size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(message)),
      ]),
    ));
}
