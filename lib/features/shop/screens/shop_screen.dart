import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_responsive.dart';
import '../../../core/widgets/vr_skeletons.dart';
import '../../home/widgets/product_card.dart';
import '../../search/models/product_query.dart';
import '../../search/providers/search_provider.dart';
import '../models/shop_model.dart';
import '../providers/shop_provider.dart';

/// A single shop's storefront: Obsidian/Saffron header + category filter chips + product grid.
class ShopScreen extends ConsumerStatefulWidget {
  final Shop shop;
  const ShopScreen({super.key, required this.shop});

  @override
  ConsumerState<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends ConsumerState<ShopScreen> {
  int? _categoryId;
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
    final c = context.vr;
    final state = ref.watch(searchProvider(_query));
    final cats = ref.watch(shopCategoriesProvider(widget.shop.id));

    return Scaffold(
      backgroundColor: c.page,
      appBar: AppBar(title: Text(widget.shop.name)),
      body: Column(
        children: [
          _ShopHeader(shop: widget.shop),
          cats.maybeWhen(
            data: (list) => list.isEmpty
                ? const SizedBox.shrink()
                : Container(
                    color: c.card,
                    height: 48,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      children: [
                        _chip('All', _categoryId == null, () => setState(() => _categoryId = null)),
                        ...list.map((cat) => _chip(cat.name, _categoryId == cat.id, () => setState(() => _categoryId = cat.id))),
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
    final c = context.vr;
    if (state.loading) {
      return const VrProductGridSkeleton(count: 6, cardHeight: kProductCardHeight);
    }
    if (state.products.isEmpty) {
      return const EmptyState(
        icon: Icons.storefront_outlined,
        title: 'No products in this category',
        message: 'Try selecting All to view everything from this shop.',
      );
    }
    return RefreshIndicator(
      color: c.accent,
      onRefresh: () => ref.read(searchProvider(_query).notifier).reload(),
      child: LayoutBuilder(builder: (_, constraints) {
        final cols = vrGridColumns(constraints.maxWidth);
        return GridView.builder(
          controller: _scroll,
          padding: const EdgeInsets.all(12),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: kProductCardHeight,
          ),
          itemCount: state.products.length + (state.hasMore ? 2 : 0),
          itemBuilder: (_, i) {
            if (i >= state.products.length) {
              return Center(
                child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: c.accent)),
              );
            }
            return ProductGridCard(
              product: state.products[i],
              onTap: () => context.push('/product/${state.products[i].id}'),
            );
          },
        );
      }),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    final c = context.vr;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: selected ? c.accentTile : c.surface,
            border: Border.all(color: selected ? c.accent : c.line),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(label,
              style: TextStyle(
                fontSize: 13,
                color: selected ? c.accentDeep : c.ink,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              )),
        ),
      ),
    );
  }
}

class _ShopHeader extends StatelessWidget {
  final Shop shop;
  const _ShopHeader({required this.shop});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Container(
      color: c.card,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Row(
        children: [
          if (shop.logoUrl != null && shop.logoUrl!.isNotEmpty)
            VrImage(url: shop.logoUrl, width: 56, height: 56, fit: BoxFit.cover, radius: 14)
          else
            _logoFallback(context),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Flexible(
                    child: Text(shop.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: c.ink)),
                  ),
                  if (shop.isOfficial) ...[
                    const SizedBox(width: 6),
                    Icon(Icons.verified_rounded, size: 17, color: c.accentDeep),
                  ],
                ]),
                if (shop.tagline != null)
                  Text(shop.tagline!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: c.muted)),
                const SizedBox(height: 3),
                Row(children: [
                  Icon(Icons.star_rounded, size: 15, color: c.accent),
                  const SizedBox(width: 3),
                  Text(shop.rating.toStringAsFixed(1), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.ink)),
                  if (shop.city != null) ...[
                    const SizedBox(width: 10),
                    Icon(Icons.location_on_outlined, size: 14, color: c.muted),
                    const SizedBox(width: 2),
                    Text(shop.city!, style: TextStyle(fontSize: 12.5, color: c.muted)),
                  ],
                ]),
              ],
            ),
          ),
          if (shop.menuPdfUrl != null && shop.menuPdfUrl!.isNotEmpty) ...[
            const SizedBox(width: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                minimumSize: const Size(0, 36),
                side: BorderSide(color: c.accentLine),
                foregroundColor: c.accentDeep,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                final uri = Uri.tryParse(shop.menuPdfUrl!);
                if (uri != null) launchUrl(uri, mode: LaunchMode.externalApplication);
              },
              icon: const Icon(Icons.picture_as_pdf_rounded, size: 16),
              label: const Text('Catalog PDF', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _logoFallback(BuildContext context) {
    final c = context.vr;
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(color: c.accentTile, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.accentLine)),
      alignment: Alignment.center,
      child: Text(shop.name.isNotEmpty ? shop.name[0].toUpperCase() : '?',
          style: TextStyle(color: c.accentDeep, fontSize: 22, fontWeight: FontWeight.w700)),
    );
  }
}
