import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../models/wishlist_model.dart';
import '../providers/wishlist_provider.dart';

final _rupee = NumberFormat('#,##,##0', 'en_IN');

class WishlistScreen extends ConsumerWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(wishlistProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.dark,
        title: const Text('My Wishlist',
            style: TextStyle(color: Colors.white, fontSize: 18)),
      ),
      body: async.when(
        loading: () =>
            const Center(child: CircularProgressIndicator(color: AppColors.primary)),
        error: (e, _) => Center(
          child: ElevatedButton(
              onPressed: () => ref.invalidate(wishlistProvider),
              child: const Text('Retry')),
        ),
        data: (items) {
          if (items.isEmpty) return const _EmptyWishlist();
          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => ref.read(wishlistProvider.notifier).refresh(),
            child: GridView.builder(
              padding: const EdgeInsets.all(10),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                mainAxisExtent: 246,
              ),
              itemCount: items.length,
              itemBuilder: (_, i) => _WishlistCard(item: items[i]),
            ),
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
    final hasDiscount = item.discountPercent > 0;
    return GestureDetector(
      onTap: () => context.push('/product/${item.productId}'),
      child: Container(
        clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFEEEEEE)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                _image(),
                Positioned(
                  top: 4,
                  right: 4,
                  child: Material(
                    color: Colors.white,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () async {
                        await ref.read(wishlistProvider.notifier).remove(item.productId);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Removed from wishlist')),
                          );
                        }
                      },
                      child: const Padding(
                        padding: EdgeInsets.all(5),
                        child: Icon(Icons.favorite, color: AppColors.error, size: 18),
                      ),
                    ),
                  ),
                ),
                if (!item.inStock)
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      color: Colors.black54,
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: const Text('Out of stock',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white, fontSize: 10)),
                    ),
                  ),
              ],
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (item.brand != null)
                      Text(item.brand!,
                          style: const TextStyle(
                              fontSize: 10, color: AppColors.textGrey)),
                    Flexible(
                      child: Text(item.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, height: 1.3)),
                    ),
                    const SizedBox(height: 4),
                    Text('₹${_rupee.format(item.sellingPrice.round())}',
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w700)),
                    if (hasDiscount)
                      Text('${item.discountPercent}% off',
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.success)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _image() {
    const h = 120.0;
    if (item.imageUrl == null || item.imageUrl!.isEmpty) {
      return Container(
          height: h,
          width: double.infinity,
          color: const Color(0xFFF5F5F5),
          child: const Icon(Icons.image_outlined, color: Color(0xFFCCCCCC), size: 36));
    }
    return CachedNetworkImage(
      imageUrl: item.imageUrl!,
      height: h,
      width: double.infinity,
      fit: BoxFit.cover,
      placeholder: (_, _) => Container(height: h, color: const Color(0xFFF0F0F0)),
      errorWidget: (_, _, _) => Container(
          height: h,
          color: const Color(0xFFF5F5F5),
          child: const Icon(Icons.image_outlined, color: Color(0xFFCCCCCC), size: 36)),
    );
  }
}

class _EmptyWishlist extends StatelessWidget {
  const _EmptyWishlist();
  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.favorite_border, size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 12),
            const Text('Your wishlist is empty',
                style: TextStyle(color: AppColors.textGrey, fontSize: 15)),
            const SizedBox(height: 4),
            const Text('Tap the heart on any product to save it here',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textGrey, fontSize: 13)),
          ],
        ),
      );
}
