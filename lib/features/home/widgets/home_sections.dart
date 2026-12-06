import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../auth/models/home_model.dart';
import 'banner_slider.dart';
import 'category_grid.dart';
import 'product_card.dart';
import 'product_tiles.dart';

/// Draws one admin-arranged home section with the template its [layout] names.
/// Unknown layouts (from a newer server) fall back to standard cards.
class HomeSectionView extends StatelessWidget {
  final HomeSectionModel section;
  final void Function(ProductModel) onProduct;
  final void Function(BannerModel) onBanner;
  final void Function(CategoryModel) onCategory;
  final VoidCallback? onSeeAll;

  const HomeSectionView({
    super.key,
    required this.section,
    required this.onProduct,
    required this.onBanner,
    required this.onCategory,
    this.onSeeAll,
  });

  static Color? _color(String? hex) {
    if (hex == null || !RegExp(r'^#?[0-9a-fA-F]{6}$').hasMatch(hex)) return null;
    return Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    final s = section;
    final body = switch (s.kind) {
      'BANNERS' => _banners(),
      'CATEGORIES' => _categories(),
      _ => _products(),
    };
    final hasHeader = s.title != null && s.title!.isNotEmpty;
    final bg = _color(s.bgColorHex);
    final content = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (hasHeader)
        SectionHeader(title: s.title!, subtitle: s.subtitle, onSeeAll: s.showSeeAll ? onSeeAll : null)
      else
        const SizedBox(height: 8),
      body,
      if (bg != null) const SizedBox(height: 14),
    ]);
    if (bg == null) return content;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(color: bg),
      child: content,
    );
  }

  // ── Banners ──────────────────────────────────────────────────────────────
  Widget _banners() {
    final list = section.banners;
    switch (section.layout) {
      case 'STACKED':
        return Column(children: [
          for (final b in list)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: SizedBox(height: 172, child: BannerCard(banner: b, onTap: () => onBanner(b))),
            ),
        ]);
      case 'SPLIT':
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: list.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, mainAxisExtent: 150),
            itemBuilder: (_, i) => _SplitBanner(banner: list[i], onTap: () => onBanner(list[i])),
          ),
        );
      default:
        return HomeBannerSlider(banners: list, onTap: onBanner);
    }
  }

  // ── Categories ───────────────────────────────────────────────────────────
  Widget _categories() {
    final list = section.categories;
    if (section.layout == 'GRID') {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: list.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4, mainAxisSpacing: 12, crossAxisSpacing: 10, mainAxisExtent: 96),
          itemBuilder: (_, i) => InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => onCategory(list[i]),
            child: Column(children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(color: Brand.lavenderTile, borderRadius: BorderRadius.circular(18)),
                child: Center(child: CategoryGlyph(category: list[i])),
              ),
              const SizedBox(height: 6),
              Text(list[i].name,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11.5, color: Brand.inkSoft, height: 1.2)),
            ]),
          ),
        ),
      );
    }
    return CategoryChipRow(categories: list, onTap: onCategory);
  }

  // ── Products ─────────────────────────────────────────────────────────────
  Widget _products() {
    final list = section.products;
    Widget row(double height, double? width, Widget Function(ProductModel) tile, {double gap = 10}) => SizedBox(
          height: height,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: list.length,
            separatorBuilder: (_, _) => SizedBox(width: gap),
            itemBuilder: (_, i) => width == null ? tile(list[i]) : SizedBox(width: width, child: tile(list[i])),
          ),
        );
    Widget grid(int columns, double extent, Widget Function(ProductModel) tile) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: list.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns, mainAxisSpacing: 10, crossAxisSpacing: 10, mainAxisExtent: extent),
            itemBuilder: (_, i) => tile(list[i]),
          ),
        );

    switch (section.layout) {
      case 'HERO_CAROUSEL':
        return _HeroCarousel(products: list, onProduct: onProduct);
      case 'LARGE_CARDS':
        return row(132, 292, (p) => WideProductCard(product: p, onTap: () => onProduct(p)));
      case 'TALL_CARDS':
        final ribbon = switch (section.source) { 'NEW_ARRIVALS' => 'NEW', 'TRENDING' => 'HOT', _ => null };
        return row(292, 162, (p) => TallProductCard(product: p, ribbon: ribbon, onTap: () => onProduct(p)));
      case 'GRID_2':
        return grid(2, kProductCardHeight, (p) => ProductGridCard(product: p, onTap: () => onProduct(p)));
      case 'GRID_3':
        return grid(3, 196, (p) => MiniProductCard(product: p, onTap: () => onProduct(p)));
      case 'RANKED_LIST':
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(children: [
            for (var i = 0; i < list.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: RankedProductRow(product: list[i], rank: i + 1, onTap: () => onProduct(list[i])),
              ),
          ]),
        );
      case 'COMPACT_ROW':
        return row(140, null, (p) => ThumbProduct(product: p, onTap: () => onProduct(p)), gap: 12);
      case 'TWO_ROW_SCROLL':
        return SizedBox(
          height: 2 * 190 + 10,
          child: GridView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: list.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, mainAxisExtent: 140),
            itemBuilder: (_, i) => MiniProductCard(product: list[i], onTap: () => onProduct(list[i])),
          ),
        );
      default: // CARDS
        return row(kProductCardHeight, null, (p) => ProductCard(product: p, onTap: () => onProduct(p)), gap: 0);
    }
  }
}

/// One big product at a time, with dots.
class _HeroCarousel extends StatefulWidget {
  final List<ProductModel> products;
  final void Function(ProductModel) onProduct;
  const _HeroCarousel({required this.products, required this.onProduct});
  @override
  State<_HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<_HeroCarousel> {
  final _controller = PageController(viewportFraction: 0.9);
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        SizedBox(
          height: 220,
          child: PageView.builder(
            controller: _controller,
            itemCount: widget.products.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (_, i) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: HeroProductCard(product: widget.products[i], onTap: () => widget.onProduct(widget.products[i])),
            ),
          ),
        ),
        if (widget.products.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < widget.products.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _page ? 18 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: i == _page ? Brand.violet : Brand.lavenderLine,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
            ]),
          ),
      ]);
}

/// Half-width banner: picture with the title over a soft shade.
class _SplitBanner extends StatelessWidget {
  final BannerModel banner;
  final VoidCallback onTap;
  const _SplitBanner({required this.banner, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tint = HomeSectionView._color(banner.bgColorHex) ?? Brand.violetDeep;
    return ClipRRect(
      borderRadius: BorderRadius.circular(Brand.radius),
      child: Material(
        color: tint,
        child: InkWell(
          onTap: onTap,
          child: Stack(fit: StackFit.expand, children: [
            if (banner.imageUrl != null && banner.imageUrl!.isNotEmpty)
              CachedNetworkImage(imageUrl: banner.imageUrl!, fit: BoxFit.cover, errorWidget: (_, _, _) => const SizedBox()),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xB3000000)],
                ),
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(banner.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700, height: 1.2)),
                if (banner.subtitle != null)
                  Text(banner.subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white70, fontSize: 11)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
