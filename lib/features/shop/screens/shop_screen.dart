import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../home/widgets/product_card.dart';
import '../../search/models/product_query.dart';
import '../../search/providers/search_provider.dart';
import '../models/shop_model.dart';
import '../providers/shop_provider.dart';

/// A single shop's storefront: header + category filter chips + product grid
/// (best discounts first), all scoped to this shop's own listings/prices.
class ShopScreen extends ConsumerStatefulWidget {
  final Shop shop;
  const ShopScreen({super.key, required this.shop});

  @override
  ConsumerState<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends ConsumerState<ShopScreen> {
  int? _categoryId; // null = All
  final _scroll = ScrollController();

  ProductQuery get _query => ProductQuery(
    shopId: widget.shop.id,
    categoryId: _categoryId,
    sort: SortOption.discount,
    title: widget.shop.name,
  );

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 300) {
        ref.read(searchProvider(_query).notifier).loadMore();
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(searchProvider(_query));
    final cats = ref.watch(shopCategoriesProvider(widget.shop.id));

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: Text(
          widget.shop.name,
          style: const TextStyle(color: AppColors.textDark, fontSize: 18),
        ),
      ),
      body: Column(
        children: [
          _ShopHeader(shop: widget.shop),
          if (widget.shop.menuPdfUrl != null)
            _MenuPdfButton(url: widget.shop.menuPdfUrl!),
          // ── Category filter chips ──────────────────────────────
          cats.maybeWhen(
            data: (list) => list.isEmpty
                ? const SizedBox.shrink()
                : SizedBox(
                    height: 46,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      children: [
                        _chip(
                          'All',
                          _categoryId == null,
                          () => setState(() => _categoryId = null),
                        ),
                        ...list.map(
                          (c) => _chip(
                            c.name,
                            _categoryId == c.id,
                            () => setState(() => _categoryId = c.id),
                          ),
                        ),
                      ],
                    ),
                  ),
            orElse: () => const SizedBox.shrink(),
          ),
          const Divider(height: 1),
          Expanded(child: _grid(state)),
        ],
      ),
    );
  }

  Widget _grid(SearchState state) {
    if (state.loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (state.products.isEmpty) {
      return const Center(
        child: Text(
          'No products in this category',
          style: TextStyle(color: AppColors.textGrey),
        ),
      );
    }
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => ref.read(searchProvider(_query).notifier).reload(),
      child: GridView.builder(
        controller: _scroll,
        padding: const EdgeInsets.all(10),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          mainAxisExtent: kProductCardHeight,
        ),
        itemCount: state.products.length + (state.hasMore ? 2 : 0),
        itemBuilder: (_, i) {
          if (i >= state.products.length) {
            return const Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primary,
                ),
              ),
            );
          }
          return ProductGridCard(
            product: state.products[i],
            onTap: () => context.push('/product/${state.products[i].id}'),
          );
        },
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.15)
              : Colors.white,
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: selected ? AppColors.dark : AppColors.textDark,
            fontWeight: selected ? FontWeight.w700 : FontWeight.normal,
          ),
        ),
      ),
    ),
  );
}

class _MenuPdfButton extends StatelessWidget {
  final String url;
  const _MenuPdfButton({required this.url});

  Future<void> _open(BuildContext context) async {
    if (!await launchUrl(
          Uri.parse(url),
          mode: LaunchMode.externalApplication,
        ) &&
        context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open the menu PDF. Please try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
    child: SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => _open(context),
        icon: const Icon(Icons.menu_book_outlined),
        label: const Text('View menu (PDF)'),
      ),
    ),
  );
}

class _ShopHeader extends StatelessWidget {
  final Shop shop;
  const _ShopHeader({required this.shop});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: (shop.logoUrl != null && shop.logoUrl!.isNotEmpty)
                ? CachedNetworkImage(
                    imageUrl: shop.logoUrl!,
                    width: 56,
                    height: 56,
                    fit: BoxFit.cover,
                    errorWidget: (_, _, _) => _logoFallback(),
                  )
                : _logoFallback(),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        shop.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (shop.isOfficial) ...[
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.verified,
                        size: 16,
                        color: AppColors.primary,
                      ),
                    ],
                  ],
                ),
                if (shop.tagline != null)
                  Text(
                    shop.tagline!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textGrey,
                    ),
                  ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    const Icon(Icons.star, size: 13, color: AppColors.primary),
                    const SizedBox(width: 2),
                    Text(
                      shop.rating.toStringAsFixed(1),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textDark,
                      ),
                    ),
                    if (shop.city != null) ...[
                      const SizedBox(width: 10),
                      const Icon(
                        Icons.location_on_outlined,
                        size: 13,
                        color: AppColors.textGrey,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        shop.city!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textGrey,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _logoFallback() => Container(
    width: 56,
    height: 56,
    color: AppColors.fill,
    alignment: Alignment.center,
    child: Text(
      shop.name.isNotEmpty ? shop.name[0].toUpperCase() : '?',
      style: const TextStyle(
        color: AppColors.primary,
        fontSize: 22,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}
