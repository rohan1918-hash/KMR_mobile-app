import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_modals.dart';
import '../../../core/widgets/vr_responsive.dart';
import '../../../core/widgets/vr_skeletons.dart';
import '../../cart/providers/cart_provider.dart';
import '../../product/providers/product_provider.dart';
import '../models/wishlist_model.dart';
import '../providers/wishlist_provider.dart';

class WishlistScreen extends ConsumerWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.vr;
    final async = ref.watch(wishlistProvider);

    return Scaffold(
      backgroundColor: c.page,
      appBar: AppBar(title: const Text('My Wishlist')),
      body: async.view(
        loading: () => const VrProductGridSkeleton(count: 6, cardHeight: 264),
        error: (e, _) => ErrorView(error: e, title: "Couldn't load your wishlist", onRetry: () => ref.invalidate(wishlistProvider)),
        data: (items) {
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.favorite_border_rounded,
              title: 'Your wishlist is empty',
              message: 'Tap the heart on any product to save it here for later.',
            );
          }
          return RefreshIndicator(
            color: c.accent,
            onRefresh: () => ref.read(wishlistProvider.notifier).refresh(),
            child: LayoutBuilder(builder: (_, constraints) {
              final cols = vrGridColumns(constraints.maxWidth);
              return GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent: 304,
                ),
                itemCount: items.length,
                itemBuilder: (_, i) => _WishlistCard(item: items[i]),
              );
            }),
          );
        },
      ),
    );
  }
}

class _WishlistCard extends ConsumerWidget {
  final WishlistItem item;
  const _WishlistCard({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.vr;
    final hasDiscount = item.discountPercent > 0;
    return AppCard(
      padding: EdgeInsets.zero,
      shadow: true,
      onTap: () => context.push('/product/${item.productId}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
            child: Stack(
              children: [
                VrImage(
                  url: item.imageUrl,
                  height: 128,
                  width: double.infinity,
                  fit: BoxFit.contain,
                  radius: 12,
                  padding: const EdgeInsets.all(8),
                  studioWell: true,
                ),
                if (hasDiscount)
                  Positioned(
                    top: 6,
                    left: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(color: c.deal, borderRadius: BorderRadius.circular(999)),
                      child: Text('${item.discountPercent}% OFF',
                          style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w800)),
                    ),
                  ),
                Positioned(
                  top: 6,
                  right: 6,
                  child: Material(
                    color: c.card,
                    shape: CircleBorder(side: BorderSide(color: c.line)),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () async {
                        await ref.read(wishlistProvider.notifier).remove(item.productId);
                        if (context.mounted) showSnack(context, 'Removed from wishlist');
                      },
                      child: const Padding(
                        padding: EdgeInsets.all(6),
                        child: Icon(Icons.favorite_rounded, color: Brand.danger, size: 17),
                      ),
                    ),
                  ),
                ),
                if (!item.inStock)
                  Positioned(
                    bottom: 6,
                    left: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: Brand.obsidian.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(8)),
                      child: const Text('Out of stock', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600)),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (item.brand != null)
                    Text(item.brand!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, color: c.muted, fontWeight: FontWeight.w500)),
                  Flexible(
                    child: Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: c.ink, fontWeight: FontWeight.w500, height: 1.3)),
                  ),
                  const Spacer(),
                  Row(children: [
                    Text(rupees(item.sellingPrice), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.ink)),
                    if (hasDiscount) ...[
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(rupees(item.mrp),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11, color: c.faint, decoration: TextDecoration.lineThrough)),
                      ),
                    ],
                  ]),
                  if (item.inStock) ...[
                    const SizedBox(height: 8),
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => _openQuickSlideSheet(context, item),
                      child: Container(
                        height: 30,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: c.accentTile,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: c.line.withValues(alpha: 0.8), width: 0.85),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.swipe_right_alt_rounded, size: 15, color: c.actionAccent),
                          const SizedBox(width: 4),
                          Text('Slide to add', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.ink)),
                        ]),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openQuickSlideSheet(BuildContext context, WishlistItem item) {
    showVrModalSheet<void>(
      context: context,
      title: 'Quick Add to Cart',
      subtitle: item.name,
      builder: (_) => _WishlistQuickSlideSheet(item: item),
    );
  }
}

class _WishlistQuickSlideSheet extends ConsumerWidget {
  final WishlistItem item;
  const _WishlistQuickSlideSheet({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.vr;
    final detailAsync = ref.watch(productDetailProvider(item.productId));
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        child: detailAsync.view(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: VrSkeletonBox(height: 56, radius: 28),
          ),
          error: (e, _) => ErrorView(error: e, title: "Couldn't load seller price", onRetry: () => ref.invalidate(productDetailProvider(item.productId))),
          data: (detail) {
            final seller = detail.allSellers.isNotEmpty ? detail.allSellers.first : null;
            final shopProductId = seller?.shopProductId ?? detail.shopProductId;
            final stock = seller?.stock ?? detail.stock;
            final qty = ref.watch(cartProvider.select((s) =>
                s.valueOrNull?.items.where((i) => i.shopProductId == shopProductId).firstOrNull?.quantity ?? 0));
            return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                VrImage(url: item.imageUrl, width: 64, height: 64, fit: BoxFit.contain, radius: 14, padding: const EdgeInsets.all(6), studioWell: true),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(seller?.shopName ?? detail.shopName, style: TextStyle(fontSize: 12, color: c.muted)),
                    const SizedBox(height: 2),
                    Text(rupees(seller?.sellingPrice ?? detail.sellingPrice),
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: c.ink)),
                  ]),
                ),
                if (qty > 0) StatusPill(label: '$qty in cart', fg: c.actionAccent, bg: c.accentTile),
              ]),
              const SizedBox(height: 16),
              SlideToAddCartControl(
                isAvailable: stock > 0,
                alreadyInCart: qty > 0,
                onSlideComplete: () async {
                  final err = await ref.read(cartProvider.notifier).setListingQuantity(shopProductId, qty + 1);
                  if (!context.mounted) return err == null;
                  showSnack(context, err ?? 'Added to cart', error: err != null);
                  return err == null;
                },
              ),
            ]);
          },
        ),
      ),
    );
  }
}
