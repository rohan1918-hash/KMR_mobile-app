import 'package:flutter/material.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_responsive.dart';
import '../../auth/models/home_model.dart';

const _kImageHeight = 132.0;

/// Height of a [ProductCard] in rails and grids: every grid uses this.
const kProductCardHeight = 296.0;

/// Minimalist product tile: crisp framed image well, clean hierarchy, price/MRP,
/// saving pill, rating badge and seller line.
class ProductCard extends StatelessWidget {
  final ProductModel product;
  final double cardWidth;
  final VoidCallback? onTap;

  const ProductCard({super.key, required this.product, this.cardWidth = 156, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final hasDiscount = product.discountPercent > 0 && product.mrp > product.sellingPrice;
    final r = BorderRadius.circular(Brand.radius);
    return Container(
      width: cardWidth == double.infinity ? null : cardWidth,
      margin: EdgeInsets.only(right: cardWidth == double.infinity ? 0 : 10),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: r,
        border: Border.all(color: c.line, width: 0.85),
        boxShadow: c.isDark
            ? null
            : [BoxShadow(color: Brand.obsidian.withValues(alpha: 0.045), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: r,
          onTap: onTap,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              height: _kImageHeight,
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(7, 7, 7, 0),
              child: Stack(children: [
                Positioned.fill(
                  child: VrImage(
                    url: product.imageUrl,
                    fit: BoxFit.contain,
                    radius: 12,
                    padding: const EdgeInsets.all(8),
                    studioWell: true,
                  ),
                ),
                if (hasDiscount)
                  Positioned(
                    top: 6,
                    left: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: c.deal,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${product.discountPercent}% OFF',
                        style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w800, letterSpacing: 0.2),
                      ),
                    ),
                  ),
              ]),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (product.brandName != null && product.brandName!.isNotEmpty)
                    Text(product.brandName!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 10.5, color: c.muted, fontWeight: FontWeight.w600, letterSpacing: 0.1)),
                  Flexible(
                    child: Text(product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: c.ink, fontWeight: FontWeight.w500, height: 1.3)),
                  ),
                  if (product.ratingAvg > 0) ...[
                    const SizedBox(height: 4),
                    RatingPill(rating: product.ratingAvg, count: product.reviewCount),
                  ],
                  const Spacer(),
                  Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                    Text(rupees(product.sellingPrice),
                        style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: c.ink, letterSpacing: -0.2)),
                    if (hasDiscount) ...[
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(rupees(product.mrp),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11, color: c.faint, decoration: TextDecoration.lineThrough)),
                      ),
                    ],
                  ]),
                  if (hasDiscount)
                    Text('Save ${rupees(product.mrp - product.sellingPrice)}',
                        style: TextStyle(fontSize: 11, color: c.success, fontWeight: FontWeight.w600)),
                  if (product.shopName != null && product.shopName!.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Row(children: [
                      Icon(Icons.storefront_outlined, size: 12, color: c.faint),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(product.shopName!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 10.5, color: c.muted)),
                      ),
                    ]),
                  ],
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// "★ 4.3 (120)" in a compact stone pill matching ValleyRush_Ios.
class RatingPill extends StatelessWidget {
  final double rating;
  final int count;
  const RatingPill({super.key, required this.rating, this.count = 0});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: c.accentTile,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: c.line.withValues(alpha: 0.7), width: 0.75),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.star_rounded, size: 11.5, color: c.actionAccent),
          const SizedBox(width: 2.5),
          Text(rating.toStringAsFixed(1),
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: c.ink)),
        ]),
      ),
      if (count > 0) ...[
        const SizedBox(width: 4),
        Text('($count)', style: TextStyle(fontSize: 10.5, color: c.faint)),
      ],
    ]);
  }
}

class ProductGridCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback? onTap;
  const ProductGridCard({super.key, required this.product, this.onTap});

  @override
  Widget build(BuildContext context) => ProductCard(product: product, cardWidth: double.infinity, onTap: onTap);
}
