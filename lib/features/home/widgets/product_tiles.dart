import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../auth/models/home_model.dart';

/// Product tiles for the home-screen layouts the admin can choose. Every tile
/// shows the same facts (image, name, price, discount) at a different size.

bool _hasDiscount(ProductModel p) => p.discountPercent > 0 && p.mrp > p.sellingPrice;

Widget _image(ProductModel p, {double radius = 12, BoxFit fit = BoxFit.cover}) {
  final url = p.imageUrl;
  return ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: Container(
      color: Brand.lavender,
      child: url != null && url.isNotEmpty
          ? CachedNetworkImage(
              imageUrl: url,
              fit: fit,
              width: double.infinity,
              height: double.infinity,
              placeholder: (_, _) => const SizedBox.shrink(),
              errorWidget: (_, _, _) => const Center(child: Icon(Icons.image_outlined, color: Brand.lilac)),
            )
          : const Center(child: Icon(Icons.shopping_bag_outlined, color: Brand.lilac)),
    ),
  );
}

class _Price extends StatelessWidget {
  final ProductModel p;
  final double size;
  const _Price(this.p, {this.size = 15});
  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(rupees(p.sellingPrice), style: TextStyle(fontSize: size, fontWeight: FontWeight.w700, color: Brand.ink)),
          if (_hasDiscount(p)) ...[
            const SizedBox(width: 5),
            Flexible(
              child: Text(rupees(p.mrp),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: size * 0.72, color: Brand.faint, decoration: TextDecoration.lineThrough)),
            ),
          ],
        ],
      );
}

class _OffBadge extends StatelessWidget {
  final ProductModel p;
  final Color color;
  const _OffBadge(this.p, {this.color = Brand.violet});
  @override
  Widget build(BuildContext context) => !_hasDiscount(p)
      ? const SizedBox.shrink()
      : Container(
          // One discount style across the app: a soft green "27% off".
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(color: Brand.successBg, borderRadius: BorderRadius.circular(8)),
          child: Text('${p.discountPercent}% off',
              style: const TextStyle(color: Brand.success, fontSize: 11, fontWeight: FontWeight.w700)),
        );
}

Widget _tap(VoidCallback onTap, Widget child, {double radius = Brand.radius, Color? color, bool border = true}) =>
    Container(
      decoration: BoxDecoration(
        color: color ?? Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: border ? Border.all(color: Brand.line) : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: child),
      ),
    );

/// Big full-width card for the hero carousel.
class HeroProductCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onTap;
  const HeroProductCard({super.key, required this.product, required this.onTap});

  @override
  Widget build(BuildContext context) => _tap(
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
                _OffBadge(product, color: Brand.deal),
                const SizedBox(height: 8),
                if (product.brandName != null)
                  Text(product.brandName!.toUpperCase(),
                      maxLines: 1,
                      style: const TextStyle(fontSize: 10, letterSpacing: 0.6, color: Brand.faint, fontWeight: FontWeight.w600)),
                Text(product.name,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Brand.ink, height: 1.25)),
                const Spacer(),
                _Price(product, size: 18),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(gradient: Brand.button, borderRadius: BorderRadius.circular(20)),
                  child: const Text('Shop now', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                ),
              ]),
            ),
          ),
        ]),
      );
}

/// Wide card: image on the left, details on the right.
class WideProductCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onTap;
  const WideProductCard({super.key, required this.product, required this.onTap});

  @override
  Widget build(BuildContext context) => _tap(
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
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Brand.ink, height: 1.3)),
                if (product.ratingAvg > 0) ...[
                  const SizedBox(height: 4),
                  Row(children: [
                    const Icon(Icons.star_rounded, size: 14, color: Color(0xFFF59E0B)),
                    Text(' ${product.ratingAvg.toStringAsFixed(1)}',
                        style: const TextStyle(fontSize: 11.5, color: Brand.inkSoft, fontWeight: FontWeight.w600)),
                  ]),
                ],
                const Spacer(),
                Row(children: [Expanded(child: _Price(product)), _OffBadge(product, color: Brand.deal)]),
              ]),
            ),
          ),
        ]),
      );
}

/// Tall image card with a ribbon (e.g. NEW).
class TallProductCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onTap;
  final String? ribbon;
  const TallProductCard({super.key, required this.product, required this.onTap, this.ribbon});

  @override
  Widget build(BuildContext context) => _tap(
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
                    decoration: const BoxDecoration(
                      color: Brand.ink,
                      borderRadius: BorderRadius.horizontal(right: Radius.circular(10)),
                    ),
                    child: Text(ribbon!, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1)),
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
                  style: const TextStyle(fontSize: 12.5, color: Brand.ink, fontWeight: FontWeight.w500, height: 1.3)),
              const SizedBox(height: 4),
              _Price(product, size: 14),
            ]),
          ),
        ]),
      );
}

/// Numbered row for ranked lists ("#1 Top selling").
class RankedProductRow extends StatelessWidget {
  final ProductModel product;
  final int rank;
  final VoidCallback onTap;
  const RankedProductRow({super.key, required this.product, required this.rank, required this.onTap});

  @override
  Widget build(BuildContext context) => _tap(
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
                      color: rank <= 3 ? Brand.violet : Brand.faint)),
            ),
            SizedBox(width: 64, height: 64, child: _image(product, radius: 10)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Brand.ink, height: 1.3)),
                const SizedBox(height: 4),
                _Price(product, size: 14),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded, color: Brand.faint),
          ]),
        ),
      );
}

/// Small thumbnail with the price under it.
class ThumbProduct extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onTap;
  const ThumbProduct({super.key, required this.product, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 86,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 86, height: 86, child: _image(product, radius: 18)),
            const SizedBox(height: 6),
            Text(product.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11.5, color: Brand.inkSoft)),
            Text(rupees(product.sellingPrice),
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Brand.ink)),
          ]),
        ),
      );
}

/// Compact card for 3-column grids and two-row scrolls.
class MiniProductCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onTap;
  const MiniProductCard({super.key, required this.product, required this.onTap});

  @override
  Widget build(BuildContext context) => _tap(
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
                style: const TextStyle(fontSize: 11.5, color: Brand.ink, height: 1.25)),
            const SizedBox(height: 2),
            Text(rupees(product.sellingPrice),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Brand.ink)),
          ]),
        ),
      );
}
