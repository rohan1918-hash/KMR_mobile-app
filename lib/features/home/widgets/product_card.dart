import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../auth/models/home_model.dart';

const _kImageHeight = 132.0;

/// Height of a [ProductCard] in rails and grids: every grid uses this.
const kProductCardHeight = 296.0;

/// Product tile: the photo whole on a soft well, name, price with MRP and the
/// saving in green, rating and the selling shop. Used in rails and grids.
class ProductCard extends StatelessWidget {
  final ProductModel product;
  final double cardWidth;
  final VoidCallback? onTap;

  const ProductCard({super.key, required this.product, this.cardWidth = 156, this.onTap});

  @override
  Widget build(BuildContext context) {
    final hasDiscount = product.discountPercent > 0 && product.mrp > product.sellingPrice;
    final r = BorderRadius.circular(Brand.radius);
    return Container(
      width: cardWidth == double.infinity ? null : cardWidth,
      margin: EdgeInsets.only(right: cardWidth == double.infinity ? 0 : 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: r,
        border: Border.all(color: Brand.line),
        boxShadow: const [BoxShadow(color: Color(0x081E1145), blurRadius: 10, offset: Offset(0, 2))],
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
              margin: const EdgeInsets.fromLTRB(6, 6, 6, 0),
              decoration: BoxDecoration(color: Brand.page, borderRadius: BorderRadius.circular(12)),
              clipBehavior: Clip.antiAlias,
              child: _image(),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (product.brandName != null && product.brandName!.isNotEmpty)
                    Text(product.brandName!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 10.5, color: Brand.muted, fontWeight: FontWeight.w500)),
                  Flexible(
                    child: Text(product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, color: Brand.ink, fontWeight: FontWeight.w500, height: 1.3)),
                  ),
                  if (product.ratingAvg > 0) ...[
                    const SizedBox(height: 4),
                    RatingPill(rating: product.ratingAvg, count: product.reviewCount),
                  ],
                  const Spacer(),
                  Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                    Text(rupees(product.sellingPrice),
                        style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: Brand.ink)),
                    if (hasDiscount) ...[
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(rupees(product.mrp),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11, color: Brand.faint, decoration: TextDecoration.lineThrough)),
                      ),
                    ],
                  ]),
                  if (hasDiscount)
                    Text('${product.discountPercent}% off',
                        style: const TextStyle(fontSize: 11.5, color: Brand.success, fontWeight: FontWeight.w600)),
                  if (product.shopName != null && product.shopName!.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Row(children: [
                      const Icon(Icons.storefront_outlined, size: 12, color: Brand.faint),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(product.shopName!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 10.5, color: Brand.muted)),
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

  /// Photos are shown whole (contain), so a product is never cropped.
  Widget _image() {
    if (product.imageUrl != null && product.imageUrl!.isNotEmpty) {
      return Padding(
        padding: const EdgeInsets.all(8),
        child: CachedNetworkImage(
          imageUrl: product.imageUrl!,
          fit: BoxFit.contain,
          placeholder: (_, _) => const SizedBox.shrink(),
          errorWidget: (_, _, _) => const Center(child: Icon(Icons.image_outlined, color: Brand.lilac, size: 32)),
        ),
      );
    }
    return const Center(child: Icon(Icons.shopping_bag_outlined, color: Brand.lilac, size: 32));
  }
}

/// "★ 4.3 (120)" in a soft green pill.
class RatingPill extends StatelessWidget {
  final double rating;
  final int count;
  const RatingPill({super.key, required this.rating, this.count = 0});

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
          decoration: BoxDecoration(color: Brand.successBg, borderRadius: BorderRadius.circular(6)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(rating.toStringAsFixed(1),
                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Brand.success)),
            const SizedBox(width: 2),
            const Icon(Icons.star_rounded, size: 11, color: Brand.success),
          ]),
        ),
        if (count > 0) ...[
          const SizedBox(width: 4),
          Text('($count)', style: const TextStyle(fontSize: 10.5, color: Brand.faint)),
        ],
      ]);
}

class ProductGridCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback? onTap;
  const ProductGridCard({super.key, required this.product, this.onTap});

  @override
  Widget build(BuildContext context) => ProductCard(product: product, cardWidth: double.infinity, onTap: onTap);
}
