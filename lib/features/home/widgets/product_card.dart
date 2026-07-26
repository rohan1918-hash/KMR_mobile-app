import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../auth/models/home_model.dart';
import '../../../core/constants/app_colors.dart';

final _rupee = NumberFormat('#,##,##0', 'en_IN');

const _kImageHeight = 110.0;

class ProductCard extends StatelessWidget {
  final ProductModel product;
  final double cardWidth;
  final VoidCallback? onTap;

  const ProductCard({
    super.key,
    required this.product,
    this.cardWidth = 158,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasDiscount = product.discountPercent > 0;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: cardWidth == double.infinity ? null : cardWidth,
        margin: const EdgeInsets.only(right: 8),
        clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFEEEEEE)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Image ──────────────────────────────────────────
            Stack(
              children: [
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(8)),
                  child: _productImage(),
                ),
                if (hasDiscount)
                  Positioned(
                    top: 0,
                    left: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 3),
                      decoration: const BoxDecoration(
                        color: Color(0xFFCC0C39),
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(8),
                          bottomRight: Radius.circular(6),
                        ),
                      ),
                      child: Text(
                        '${product.discountPercent}% off',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),

            // ── Product info (Expanded so it never overflows the card) ──
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.max,
                  children: [
                    // Brand
                    if (product.brandName != null)
                      Text(
                        product.brandName!,
                        style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.textGrey,
                            fontWeight: FontWeight.w500),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),

                    // Name — Flexible so it compresses when space is tight
                    Flexible(
                      child: Text(
                        product.name,
                        style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textDark,
                            fontWeight: FontWeight.w500,
                            height: 1.3),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),

                    // Rating
                    if (product.ratingAvg > 0) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(Icons.star, size: 11, color: AppColors.primary),
                          const SizedBox(width: 2),
                          Text(
                            product.ratingAvg.toStringAsFixed(1),
                            style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.textGrey,
                                fontWeight: FontWeight.w500),
                          ),
                          if (product.reviewCount > 0)
                            Text(
                              ' (${product.reviewCount})',
                              style: const TextStyle(
                                  fontSize: 10, color: AppColors.textGrey),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 4),

                    // Selling price
                    Text(
                      '₹${_rupee.format(product.sellingPrice.round())}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),

                    // MRP + discount
                    if (hasDiscount) ...[
                      const SizedBox(height: 2),
                      Text(
                        'M.R.P: ₹${_rupee.format(product.mrp.round())}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.textGrey,
                          decoration: TextDecoration.lineThrough,
                          decorationColor: AppColors.textGrey,
                        ),
                      ),
                    ],
                    const SizedBox(height: 3),

                    // Delivery tag
                    Row(
                      children: [
                        const Icon(Icons.local_shipping_outlined,
                            size: 11, color: AppColors.success),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            product.deliveryDays <= 1
                                ? 'Tomorrow'
                                : 'In ${product.deliveryDays} days',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 10, color: AppColors.success),
                          ),
                        ),
                      ],
                    ),

                    // Shop name
                    if (product.shopName != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        'by ${product.shopName}',
                        style: const TextStyle(
                            fontSize: 10, color: AppColors.textGrey),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _productImage() {
    if (product.imageUrl != null && product.imageUrl!.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: product.imageUrl!,
        height: _kImageHeight,
        width: double.infinity,
        fit: BoxFit.cover,
        placeholder: (_, _) => const _ImageSkeleton(height: _kImageHeight),
        errorWidget: (_, _, _) => const _ImagePlaceholder(height: _kImageHeight),
      );
    }
    return const _ImagePlaceholder(height: _kImageHeight);
  }
}

class _ImageSkeleton extends StatelessWidget {
  final double height;
  const _ImageSkeleton({required this.height});
  @override
  Widget build(BuildContext context) => Container(
        height: height,
        color: const Color(0xFFF0F0F0),
      );
}

class _ImagePlaceholder extends StatelessWidget {
  final double height;
  const _ImagePlaceholder({required this.height});
  @override
  Widget build(BuildContext context) => Container(
        height: height,
        color: const Color(0xFFF5F5F5),
        child: const Center(
          child: Icon(Icons.image_outlined, color: Color(0xFFCCCCCC), size: 36),
        ),
      );
}

class ProductGridCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback? onTap;

  const ProductGridCard({super.key, required this.product, this.onTap});

  @override
  Widget build(BuildContext context) =>
      ProductCard(product: product, cardWidth: double.infinity, onTap: onTap);
}
