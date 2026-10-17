import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../auth/models/home_model.dart';

const _kImageHeight = 128.0;

/// Product tile: soft lavender image well, name, price with MRP and
/// discount, rating and the selling shop.
class ProductCard extends StatelessWidget {
  final ProductModel product;
  final double cardWidth;
  final VoidCallback? onTap;

  const ProductCard({super.key, required this.product, this.cardWidth = 156, this.onTap});

  @override
  Widget build(BuildContext context) {
    final hasDiscount = product.discountPercent > 0 && product.mrp > product.sellingPrice;
    return Container(
      width: cardWidth == double.infinity ? null : cardWidth,
      margin: EdgeInsets.only(right: cardWidth == double.infinity ? 0 : 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(Brand.radius),
        border: Border.all(color: Brand.line),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(Brand.radius),
          onTap: onTap,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stack(children: [
              Container(
                height: _kImageHeight,
                margin: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: Brand.lavender, borderRadius: BorderRadius.circular(12)),
                clipBehavior: Clip.antiAlias,
                child: _image(),
              ),
              if (hasDiscount)
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(color: Brand.violet, borderRadius: BorderRadius.circular(8)),
                    child: Text('${product.discountPercent}% OFF',
                        style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w700, letterSpacing: 0.3)),
                  ),
                ),
            ]),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 2, 10, 10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (product.brandName != null)
                    Text(product.brandName!.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 9.5, letterSpacing: 0.6, color: Brand.faint, fontWeight: FontWeight.w600)),
                  Flexible(
                    child: Text(product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, color: Brand.ink, fontWeight: FontWeight.w500, height: 1.3)),
                  ),
                  if (product.ratingAvg > 0) ...[
                    const SizedBox(height: 3),
                    Row(children: [
                      const Icon(Icons.star_rounded, size: 13, color: Color(0xFFF59E0B)),
                      const SizedBox(width: 2),
                      Text(product.ratingAvg.toStringAsFixed(1),
                          style: const TextStyle(fontSize: 11, color: Brand.inkSoft, fontWeight: FontWeight.w600)),
                      if (product.reviewCount > 0)
                        Text(' (${product.reviewCount})', style: const TextStyle(fontSize: 11, color: Brand.faint)),
                    ]),
                  ],
                  const Spacer(),
                  Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                    Text(rupees(product.sellingPrice),
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Brand.ink)),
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
                  if (product.shopName != null)
                    Text('by ${product.shopName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 10.5, color: Brand.muted)),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _image() {
    if (product.imageUrl != null && product.imageUrl!.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: product.imageUrl!,
        width: double.infinity,
        height: _kImageHeight,
        fit: BoxFit.cover,
        placeholder: (_, _) => const SizedBox.shrink(),
        errorWidget: (_, _, _) => const Center(child: Icon(Icons.image_outlined, color: Brand.lilac, size: 34)),
      );
    }
    return const Center(child: Icon(Icons.shopping_bag_outlined, color: Brand.lilac, size: 34));
  }
}

class ProductGridCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback? onTap;
  const ProductGridCard({super.key, required this.product, this.onTap});

  @override
  Widget build(BuildContext context) => ProductCard(product: product, cardWidth: double.infinity, onTap: onTap);
}
