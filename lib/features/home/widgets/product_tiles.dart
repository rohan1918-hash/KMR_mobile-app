import 'package:flutter/material.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_responsive.dart';
import '../../auth/models/home_model.dart';

/// Product tiles for admin-selected home-screen and collection layouts.

bool _hasDiscount(ProductModel p) => p.discountPercent > 0 && p.mrp > p.sellingPrice;

Widget _image(ProductModel p, {double radius = 12, BoxFit fit = BoxFit.contain}) => VrImage(
      url: p.imageUrl,
      fit: fit,
      radius: radius,
      studioWell: true,
    );

class _Price extends StatelessWidget {
  final ProductModel p;
  final double size;
  const _Price(this.p, {this.size = 15});
  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(rupees(p.sellingPrice),
            style: TextStyle(fontSize: size, fontWeight: FontWeight.w700, color: c.ink, letterSpacing: -0.2)),
        if (_hasDiscount(p)) ...[
          const SizedBox(width: 5),
          Flexible(
            child: Text(rupees(p.mrp),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: size * 0.72, color: c.faint, decoration: TextDecoration.lineThrough)),
          ),
        ],
      ],
    );
  }
}

class _OffBadge extends StatelessWidget {
  final ProductModel p;
  const _OffBadge(this.p);
  @override
  Widget build(BuildContext context) => !_hasDiscount(p)
      ? const SizedBox.shrink()
      : Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(color: context.vr.deal, borderRadius: BorderRadius.circular(999)),
          child: Text('${p.discountPercent}% OFF',
              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.2)),
        );
}

Widget _tap(BuildContext context, VoidCallback onTap, Widget child, {double radius = Brand.radius}) {
  final c = context.vr;
  return Container(
    decoration: BoxDecoration(
      color: c.card,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: c.line, width: 0.85),
      boxShadow: c.isDark ? null : [BoxShadow(color: Brand.obsidian.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 3))],
    ),
    child: Material(
      type: MaterialType.transparency,
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: child),
    ),
  );
}

/// Big full-width card for the hero carousel.
class HeroProductCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onTap;
  const HeroProductCard({super.key, required this.product, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return _tap(
      context,
      onTap,
      radius: Brand.radiusLg,
      Row(children: [
        Expanded(
          flex: 11,
          child: Padding(padding: const EdgeInsets.all(10), child: _image(product, radius: 16)),
        ),
        Expanded(
          flex: 10,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 16, 14, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _OffBadge(product),
              const SizedBox(height: 8),
              if (product.brandName != null)
                Text(product.brandName!.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10, letterSpacing: 0.7, color: c.faint, fontWeight: FontWeight.w600)),
              Text(product.name,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.ink, height: 1.25)),
              const Spacer(),
              _Price(product, size: 18),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  gradient: c.isDark ? Brand.buttonDark : Brand.button,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('Shop now', style: TextStyle(color: c.onAccent, fontSize: 12, fontWeight: FontWeight.w600)),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// Wide card: image on the left, details on the right.
class WideProductCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onTap;
  const WideProductCard({super.key, required this.product, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return _tap(
      context,
      onTap,
      Row(children: [
        SizedBox(width: 108, child: Padding(padding: const EdgeInsets.all(8), child: _image(product))),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(2, 12, 12, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: c.ink, height: 1.3)),
              if (product.ratingAvg > 0) ...[
                const SizedBox(height: 4),
                Row(children: [
                  const Icon(Icons.star_rounded, size: 14, color: Brand.saffronBright),
                  Text(' ${product.ratingAvg.toStringAsFixed(1)}',
                      style: TextStyle(fontSize: 11.5, color: c.inkSoft, fontWeight: FontWeight.w600)),
                ]),
              ],
              const Spacer(),
              Row(children: [Expanded(child: _Price(product)), _OffBadge(product)]),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// Tall image card with an Obsidian & Golden Saffron ribbon.
class TallProductCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onTap;
  final String? ribbon;
  const TallProductCard({super.key, required this.product, required this.onTap, this.ribbon});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return _tap(
      context,
      onTap,
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Stack(children: [
            Positioned.fill(child: Padding(padding: const EdgeInsets.all(6), child: _image(product))),
            if (ribbon != null)
              Positioned(
                top: 14,
                left: 0,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(10, 3, 10, 3),
                  decoration: BoxDecoration(
                    color: c.isDark ? Brand.saffronActionDark : Brand.obsidianAction,
                    borderRadius: const BorderRadius.horizontal(right: Radius.circular(10)),
                  ),
                  child: Text(ribbon!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                      )),
                ),
              ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 2, 10, 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(product.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, color: c.ink, fontWeight: FontWeight.w500, height: 1.3)),
            const SizedBox(height: 4),
            _Price(product, size: 14),
          ]),
        ),
      ]),
    );
  }
}

/// Numbered row for ranked lists ("#1 Top selling").
class RankedProductRow extends StatelessWidget {
  final ProductModel product;
  final int rank;
  final VoidCallback onTap;
  const RankedProductRow({super.key, required this.product, required this.rank, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return _tap(
      context,
      onTap,
      Padding(
        padding: const EdgeInsets.all(10),
        child: Row(children: [
          SizedBox(
            width: 34,
            child: Text('#$rank',
                style: TextStyle(
                    fontSize: rank <= 3 ? 20 : 16,
                    fontWeight: FontWeight.w800,
                    color: rank <= 3 ? c.accentDeep : c.faint)),
          ),
          SizedBox(width: 64, height: 64, child: _image(product, radius: 10)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: c.ink, height: 1.3)),
              const SizedBox(height: 4),
              _Price(product, size: 14),
            ]),
          ),
          Icon(Icons.chevron_right_rounded, color: c.faint),
        ]),
      ),
    );
  }
}

/// Small thumbnail with the price under it.
class ThumbProduct extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onTap;
  const ThumbProduct({super.key, required this.product, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 86,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 86, height: 86, child: _image(product, radius: 18)),
          const SizedBox(height: 6),
          Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: c.inkSoft)),
          Text(rupees(product.sellingPrice), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: c.ink)),
        ]),
      ),
    );
  }
}

/// Compact card for 3-column grids and two-row scrolls.
class MiniProductCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onTap;
  const MiniProductCard({super.key, required this.product, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return _tap(
      context,
      onTap,
      radius: 14,
      Padding(
        padding: const EdgeInsets.all(6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Stack(children: [
              Positioned.fill(child: _image(product, radius: 10)),
              Positioned(top: 4, left: 4, child: _OffBadge(product)),
            ]),
          ),
          const SizedBox(height: 6),
          Text(product.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, color: c.ink, height: 1.25)),
          const SizedBox(height: 2),
          Text(rupees(product.sellingPrice), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.ink)),
        ]),
      ),
    );
  }
}
