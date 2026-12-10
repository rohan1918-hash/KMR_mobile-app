import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../cart/models/cart_model.dart';
import '../../cart/providers/cart_provider.dart';
import '../models/food_models.dart';

/// Food mode palette aligned with `ValleyRush_Ios` Obsidian & Saffron Flame tokens.
class Food {
  Food._();
  static const flame = Color(0xFFC44324);
  static const pink = Color(0xFF9C2D36);
  static const ember = Color(0xFFB33B1E);
  static const cream = Color(0xFFF5F5F2);
  static const peach = Color(0xFFFBECE4);
  static const leaf = Color(0xFF168A42);

  static Color flameOf(VrColors c) => c.isDark ? const Color(0xFFF26E4D) : flame;
  static Color pinkOf(VrColors c) => c.isDark ? const Color(0xFFD95562) : pink;
  static Color emberOf(VrColors c) => c.isDark ? const Color(0xFFF58958) : ember;
  static Color creamOf(VrColors c) => c.isDark ? const Color(0xFF0D0E11) : cream;
  static Color peachOf(VrColors c) => c.isDark ? const Color(0xFF271C19) : peach;
  static Color leafOf(VrColors c) => c.isDark ? const Color(0xFF4ADE80) : leaf;

  static const LinearGradient sunset = LinearGradient(
    colors: [flame, pink],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const LinearGradient night = LinearGradient(
    colors: [Color(0xFF0E0F14), Color(0xFF1D1615), Color(0xFF3C2117)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

/// The square veg / non-veg / egg mark every Indian menu uses.
class VegMark extends StatelessWidget {
  final FoodType? type;
  final double size;
  const VegMark(this.type, {super.key, this.size = 15});

  static Color colorOf(FoodType? t) => switch (t) {
        FoodType.veg => const Color(0xFF16A34A),
        FoodType.egg => const Color(0xFFD97706),
        _ => const Color(0xFFDC2626),
      };

  @override
  Widget build(BuildContext context) {
    if (type == null) return const SizedBox.shrink();
    final color = colorOf(type);
    return Semantics(
      label: switch (type!) { FoodType.veg => 'Veg', FoodType.nonVeg => 'Non-veg', FoodType.egg => 'Egg' },
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: context.vr.card,
          border: Border.all(color: color, width: 1.5),
          borderRadius: BorderRadius.circular(3),
        ),
        alignment: Alignment.center,
        child: type == FoodType.nonVeg
            ? Icon(Icons.change_history_rounded, size: size * 0.66, color: color)
            : Container(width: size * 0.46, height: size * 0.46, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      ),
    );
  }
}

/// "30% OFF" obsidian-gold capsule matching iOS `OfferTagView`.
class OfferTag extends StatelessWidget {
  final String text;
  final double fontSize;
  const OfferTag(this.text, {super.key, this.fontSize = 11});
  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: fontSize * 0.78, vertical: fontSize * 0.28),
      decoration: BoxDecoration(
        color: const Color(0xFF13161D),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: c.isDark ? Brand.saffronLight.withValues(alpha: 0.36) : Brand.saffronLight.withValues(alpha: 0.28),
          width: 0.85,
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: const Color(0xFFF2BC5E),
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.3,
          height: 1.25,
        ),
      ),
    );
  }
}

/// ★ 4.5 obsidian capsule with gold star matching iOS `RatingPillView`.
class RatingPill extends StatelessWidget {
  final double rating;
  const RatingPill(this.rating, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
        decoration: BoxDecoration(
          color: const Color(0xFF13161D),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14), width: 0.8),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.star_rounded, color: Color(0xFFF2BC5E), size: 13),
          const SizedBox(width: 3),
          Text(rating <= 0 ? 'New' : rating.toStringAsFixed(1),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11.5, height: 1.2)),
        ]),
      );
}

/// A food photo, resized in memory & cached on disk so fast 90/120Hz scrolling stays crisp.
class FoodImage extends StatelessWidget {
  final String? url;
  final double iconSize;
  final int cacheWidth;
  final int cacheHeight;
  const FoodImage(this.url, {super.key, this.iconSize = 34, this.cacheWidth = 420, this.cacheHeight = 320});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final placeholder = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: c.isDark ? [const Color(0xFF241B16), const Color(0xFF1A161A)] : const [Color(0xFFFFEFE5), Color(0xFFFEF4DC)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(child: Icon(Icons.restaurant_rounded, size: iconSize, color: Food.flame.withValues(alpha: 0.5))),
    );
    if (url == null || url!.isEmpty) return placeholder;
    return CachedNetworkImage(
      imageUrl: url!,
      fit: BoxFit.cover,
      memCacheWidth: cacheWidth,
      memCacheHeight: cacheHeight,
      maxWidthDiskCache: cacheWidth * 2,
      fadeInDuration: const Duration(milliseconds: 110),
      fadeOutDuration: Duration.zero,
      placeholder: (_, _) => placeholder,
      errorWidget: (_, _, _) => placeholder,
    );
  }
}

/// A restaurant's cover: its photo, or an Obsidian/Saffron gradient with its initial.
class RestaurantCover extends StatelessWidget {
  final Restaurant restaurant;
  final double initialSize;
  final int cacheWidth;
  const RestaurantCover(this.restaurant, {super.key, this.initialSize = 64, this.cacheWidth = 480});

  static const _palettes = [
    [Color(0xFF1B1618), Color(0xFFD97706)],
    [Color(0xFF0D0E12), Color(0xFFE0441B)],
    [Color(0xFF231810), Color(0xFFF59E0B)],
    [Color(0xFF121C18), Color(0xFF15803D)],
    [Color(0xFF181622), Color(0xFFB45309)],
  ];

  bool get hasPhoto => (restaurant.coverUrl ?? restaurant.logoUrl ?? '').isNotEmpty;

  @override
  Widget build(BuildContext context) {
    if (hasPhoto) {
      return FoodImage(
        restaurant.coverUrl ?? restaurant.logoUrl,
        cacheWidth: cacheWidth,
        cacheHeight: cacheWidth,
      );
    }
    final p = _palettes[restaurant.id % _palettes.length];
    return Container(
      decoration: BoxDecoration(gradient: LinearGradient(colors: p, begin: Alignment.topLeft, end: Alignment.bottomRight)),
      child: Stack(fit: StackFit.expand, children: [
        Positioned(
          right: -30,
          top: -30,
          child: Icon(Icons.restaurant_rounded, size: initialSize * 2.6, color: Colors.white.withValues(alpha: 0.10)),
        ),
        Center(
          child: Text(
            restaurant.name.trim().isEmpty ? '?' : restaurant.name.trim()[0].toUpperCase(),
            style: TextStyle(color: Colors.white.withValues(alpha: 0.92), fontSize: initialSize, fontWeight: FontWeight.w900),
          ),
        ),
      ]),
    );
  }
}

/// A restaurant on the food home: clean header with rating/ETA/offers and optional dish slider,
/// using RepaintBoundary & zero saveLayers for fluid 90/120Hz scrolling.
class RestaurantCard extends StatelessWidget {
  final Restaurant restaurant;
  final VoidCallback onTap;
  const RestaurantCard({super.key, required this.restaurant, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final r = restaurant;
    final mutedClosed = !r.open;
    final card = Material(
      color: c.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: mutedClosed ? c.line.withValues(alpha: 0.6) : c.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (r.highlights.isEmpty) ...[
            AspectRatio(
              aspectRatio: 16 / 8.2,
              child: Stack(fit: StackFit.expand, children: [
                RestaurantCover(r, cacheWidth: 680),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        mutedClosed
                            ? const Color(0xCC0D0E12)
                            : (RestaurantCover(r).hasPhoto ? const Color(0xC00D0E12) : const Color(0x4D0D0E12)),
                      ],
                      stops: const [0.42, 1],
                    ),
                  ),
                ),
                if (r.bestDiscount > 0)
                  Positioned(
                    left: 14,
                    right: r.eta.trim().isNotEmpty ? 108 : 14,
                    bottom: 12,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('UP TO', style: TextStyle(color: Brand.saffronLight, fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 1)),
                      Text('${r.bestDiscount}% OFF',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900, height: 1.05, letterSpacing: -0.5)),
                    ]),
                  ),
                if (r.pureVeg)
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(20)),
                      child: const Row(mainAxisSize: MainAxisSize.min, children: [
                        VegMark(FoodType.veg, size: 12),
                        SizedBox(width: 5),
                        Text('Pure veg', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF15803D))),
                      ]),
                    ),
                  ),
                if (mutedClosed)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(color: Brand.obsidian, borderRadius: BorderRadius.circular(20)),
                      child: const Text('Closed now', style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)),
                    ),
                  ),
                if (r.eta.trim().isNotEmpty)
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(20)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.schedule_rounded, size: 13, color: c.ink),
                        const SizedBox(width: 4),
                        Text(r.eta, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: c.ink)),
                      ]),
                    ),
                  ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                    child: Text(r.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: mutedClosed ? c.muted : c.ink, letterSpacing: -0.2)),
                  ),
                  const SizedBox(width: 8),
                  RatingPill(r.rating),
                ]),
                const SizedBox(height: 4),
                Text(
                  [if (r.cuisines != null) r.cuisines!, if (r.dishCount > 0) '${r.dishCount} dishes'].join('  ·  '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, color: c.muted),
                ),
                if (r.offerCount > 0) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(10), border: Border.all(color: c.accentLine)),
                    child: Row(children: [
                      const Text('🔥', style: TextStyle(fontSize: 13)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text('${r.offerCount} ${r.offerCount == 1 ? 'dish' : 'dishes'} on offer',
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: c.isDark ? Brand.saffronLight : Food.ember)),
                      ),
                    ]),
                  ),
                ],
              ]),
            ),
          ] else ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 14, 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(width: 76, height: 76, child: RestaurantCover(r, initialSize: 32, cacheWidth: 200)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(
                        child: Text(r.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: mutedClosed ? c.muted : c.ink, letterSpacing: -0.2)),
                      ),
                      const SizedBox(width: 8),
                      RatingPill(r.rating),
                    ]),
                    const SizedBox(height: 3),
                    Text(
                      [if (r.cuisines != null) r.cuisines!, r.eta].join('  ·  '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, color: c.muted),
                    ),
                    const SizedBox(height: 7),
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      if (mutedClosed)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: Brand.obsidian, borderRadius: BorderRadius.circular(8)),
                          child: const Text('Closed now', style: TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700)),
                        ),
                      if (r.bestDiscount > 0) OfferTag('UP TO ${r.bestDiscount}% OFF', fontSize: 10.5),
                      if (r.pureVeg)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(color: const Color(0xFFEFFAF2), borderRadius: BorderRadius.circular(8)),
                          child: const Row(mainAxisSize: MainAxisSize.min, children: [
                            VegMark(FoodType.veg, size: 11),
                            SizedBox(width: 4),
                            Text('Pure veg', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF15803D))),
                          ]),
                        ),
                    ]),
                  ]),
                ),
              ]),
            ),
            SizedBox(
              height: 150,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                itemCount: r.highlights.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, i) => _HighlightTile(r.highlights[i], onTap: onTap),
              ),
            ),
          ],
        ]),
      ),
    );
    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          boxShadow: c.isDark ? null : const [BoxShadow(color: Color(0x0D0D0E12), blurRadius: 10, offset: Offset(0, 4))],
        ),
        child: card,
      ),
    );
  }
}

/// One dish on a restaurant's card: photo, veg mark, name and price.
class _HighlightTile extends StatelessWidget {
  final DishHighlight h;
  final VoidCallback onTap;
  const _HighlightTile(this.h, {required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return RepaintBoundary(
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 112,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 112,
                height: 80,
                child: FoodImage(h.imageUrl, iconSize: 24, cacheWidth: 260, cacheHeight: 200),
              ),
            ),
            const SizedBox(height: 6),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (h.foodType != null) ...[
                Padding(padding: const EdgeInsets.only(top: 2), child: VegMark(h.foodType!, size: 10)),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Text(h.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.ink, height: 1.25)),
              ),
            ]),
            const Spacer(),
            Text(h.hasSizes ? 'from ${_price(h.price)}' : _price(h.price),
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: c.ink)),
          ]),
        ),
      ),
    );
  }
}

/// ADD → − 1 + for a dish, kept in step with the cart (per selected size when sized).
class DishAddButton extends ConsumerStatefulWidget {
  final Dish dish;
  final DishSize? selectedSize;
  final bool compact;
  const DishAddButton({super.key, required this.dish, this.selectedSize, this.compact = false});
  @override
  ConsumerState<DishAddButton> createState() => _DishAddButtonState();
}

class _DishAddButtonState extends ConsumerState<DishAddButton> {
  bool _busy = false;

  Future<void> _set(int qty, {int? variantId}) async {
    if (ref.read(authProvider).valueOrNull == null) {
      context.push('/login');
      return;
    }
    setState(() => _busy = true);
    final error = await ref.read(cartProvider.notifier).setListingQuantity(widget.dish.listingId, qty, variantId: variantId);
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error)));
    }
  }

  /// Dishes with sizes without a preselected chip: ask which size, then add one more.
  Future<void> _addSize() async {
    final d = widget.dish;
    final size = await showModalBottomSheet<DishSize>(
      context: context,
      showDragHandle: true,
      backgroundColor: context.vr.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => SizePicker(dish: d),
    );
    if (size == null || !mounted) return;
    final inCart = ref
            .read(cartProvider)
            .valueOrNull
            ?.items
            .where((i) => i.shopProductId == d.listingId && i.variantId == size.id)
            .firstOrNull
            ?.quantity ??
        0;
    await _set(inCart + 1, variantId: size.id);
  }

  /// One less of a sized dish: decrements directly if one size is in cart; otherwise links to cart.
  Future<void> _lessSized(List<CartItemModel> lines) async {
    if (lines.length == 1) return _set(lines.first.quantity - 1, variantId: lines.first.variantId);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('${widget.dish.name} is in your cart in ${lines.length} sizes. Change them in the cart.'),
        action: SnackBarAction(label: 'Cart', onPressed: () => context.push('/cart')),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final d = widget.dish;
    final picked = widget.selectedSize;
    final lines = ref.watch(cartProvider.select((cState) =>
        cState.valueOrNull?.items.where((i) => i.shopProductId == d.listingId).toList() ?? const <CartItemModel>[]));

    final int qty;
    final bool availableNow;
    if (picked != null) {
      qty = lines.where((i) => i.variantId == picked.id).firstOrNull?.quantity ?? 0;
      availableNow = d.restaurantOpen && d.available && picked.available;
    } else {
      qty = lines.fold<int>(0, (a, i) => a + i.quantity);
      availableNow = d.orderable;
    }

    final w = widget.compact ? 84.0 : 96.0;
    final h = widget.compact ? 34.0 : 38.0;

    if (!availableNow) {
      return Container(
        width: w,
        height: h,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.line)),
        child: Text(d.restaurantOpen ? 'Sold out' : 'Closed',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: c.faint)),
      );
    }

    final Widget child;
    if (qty == 0) {
      child = Semantics(
        key: const ValueKey('add'),
        button: true,
        label: 'Add ${d.name}',
        excludeSemantics: true,
        child: GestureDetector(
          onTap: _busy
              ? null
              : () {
                  if (picked != null) {
                    _set(1, variantId: picked.id);
                  } else if (d.hasSizes) {
                    _addSize();
                  } else {
                    _set(1);
                  }
                },
          child: Container(
            width: w,
            height: h,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Food.flame.withValues(alpha: 0.6), width: 1.3),
            ),
            child: _busy
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Food.flame))
                : Text('ADD',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: c.isDark ? Brand.saffronLight : Food.ember, letterSpacing: 0.6)),
          ),
        ),
      );
    } else {
      child = Container(
        key: const ValueKey('stepper'),
        width: w,
        height: h,
        decoration: BoxDecoration(gradient: Food.sunset, borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          Expanded(
            child: InkResponse(
              onTap: _busy
                  ? null
                  : () {
                      if (picked != null) {
                        _set(qty - 1, variantId: picked.id);
                      } else if (d.hasSizes) {
                        _lessSized(lines);
                      } else {
                        _set(qty - 1);
                      }
                    },
              child: Semantics(label: 'One less', child: const Icon(Icons.remove_rounded, color: Colors.white, size: 18)),
            ),
          ),
          _busy
              ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Text('$qty', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
          Expanded(
            child: InkResponse(
              onTap: _busy
                  ? null
                  : () {
                      if (picked != null) {
                        _set(qty + 1, variantId: picked.id);
                      } else if (d.hasSizes) {
                        _addSize();
                      } else {
                        _set(qty + 1);
                      }
                    },
              child: Semantics(label: 'One more', child: const Icon(Icons.add_rounded, color: Colors.white, size: 18)),
            ),
          ),
        ]),
      );
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 140),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: child,
    );
  }
}

String _price(double v) => rupees(v);

/// "Choose a size": clean segmented list showing price, MRP, and availability per size.
class SizePicker extends StatelessWidget {
  final Dish dish;
  const SizePicker({super.key, required this.dish});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final d = dish;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            if (d.foodType != null) ...[VegMark(d.foodType!, size: 14), const SizedBox(width: 8)],
            Expanded(
              child: Text(d.name,
                  maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: c.ink)),
            ),
          ]),
          const SizedBox(height: 4),
          Text('Choose a size', style: TextStyle(fontSize: 13, color: c.muted)),
          const SizedBox(height: 12),
          for (final z in d.sizes)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: z.available ? c.card : c.surface,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: c.line)),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: z.available ? () => Navigator.pop(context, z) : null,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                    child: Row(children: [
                      Expanded(
                        child: Text(z.name,
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: z.available ? c.ink : c.faint)),
                      ),
                      if (!z.available)
                        Text('Sold out', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.faint))
                      else ...[
                        if (z.mrp > z.price) ...[
                          Text(_price(z.mrp), style: TextStyle(fontSize: 12.5, color: c.faint, decoration: TextDecoration.lineThrough)),
                          const SizedBox(width: 6),
                        ],
                        Text(_price(z.price), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: c.ink)),
                        const SizedBox(width: 8),
                        const Icon(Icons.add_circle_rounded, color: Food.flame, size: 22),
                      ],
                    ]),
                  ),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

/// A dish in a menu: veg mark, bestseller/offer/prep badges, interactive size selector pills,
/// dynamic pricing, description, cached photo, and instant ADD / - qty + control.
class DishRow extends ConsumerStatefulWidget {
  final Dish dish;
  final bool showRestaurant;
  final int? etaMin;
  final VoidCallback? onTap;
  const DishRow({super.key, required this.dish, this.showRestaurant = false, this.etaMin, this.onTap});

  @override
  ConsumerState<DishRow> createState() => _DishRowState();
}

class _DishRowState extends ConsumerState<DishRow> {
  DishSize? _selectedSize;

  @override
  void didUpdateWidget(covariant DishRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dish.listingId != widget.dish.listingId) {
      _selectedSize = null;
    } else if (_selectedSize != null) {
      _selectedSize = widget.dish.sizes.where((z) => z.id == _selectedSize!.id).firstOrNull;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final d = widget.dish;
    final sel = _selectedSize;
    final double displayPrice = sel != null ? sel.price : (d.hasSizes ? d.startingPrice : d.price);
    final double displayMrp = sel != null ? sel.mrp : d.mrp;
    final int displayDiscount = sel != null ? sel.discountPercent : d.discountPercent;
    final bool displayOffer = displayDiscount > 0 && displayMrp > displayPrice;
    final int? prep = d.prepMinutes ?? widget.etaMin;

    // Track per-size cart counts lightly for pill badges.
    final cartVariantCounts = d.hasSizes
        ? ref.watch(cartProvider.select((s) {
            final map = <int, int>{};
            for (final i in s.valueOrNull?.items ?? const <CartItemModel>[]) {
              if (i.shopProductId == d.listingId && i.variantId != null && i.quantity > 0) {
                map[i.variantId!] = (map[i.variantId!] ?? 0) + i.quantity;
              }
            }
            return map;
          }))
        : const <int, int>{};

    return RepaintBoundary(
      child: InkWell(
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    VegMark(d.foodType),
                    if (d.bestseller)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(6), border: Border.all(color: c.accentLine)),
                        child: Text('Bestseller', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: c.accentDeep)),
                      ),
                    if (sel != null ? displayOffer : d.onOffer)
                      OfferTag(
                        '${sel == null && d.hasSizes ? 'UP TO ' : ''}$displayDiscount% OFF',
                        fontSize: 10,
                      ),
                    if (!d.available)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(6)),
                        child: Text('Sold out', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: c.faint)),
                      ),
                  ],
                ),
                const SizedBox(height: 7),
                Text(
                  d.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: d.available ? c.ink : c.muted, height: 1.25),
                ),
                if (widget.showRestaurant)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      d.restaurantName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: c.isDark ? Brand.saffronLight : Food.ember, fontWeight: FontWeight.w600),
                    ),
                  ),
                const SizedBox(height: 6),
                Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                  Text(
                    sel == null && d.hasSizes ? 'From ${_price(displayPrice)}' : _price(displayPrice),
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: d.available ? c.ink : c.muted),
                  ),
                  if (displayOffer) ...[
                    const SizedBox(width: 6),
                    Text(_price(displayMrp), style: TextStyle(fontSize: 12.5, color: c.faint, decoration: TextDecoration.lineThrough)),
                  ],
                  if (prep != null && prep > 0) ...[
                    const SizedBox(width: 8),
                    Icon(Icons.schedule_rounded, size: 12.5, color: c.muted),
                    const SizedBox(width: 3),
                    Text('~$prep min', style: TextStyle(fontSize: 11.5, color: c.muted, fontWeight: FontWeight.w600)),
                  ],
                ]),
                if (d.hasSizes) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final z in d.sizes)
                        _SizePill(
                          size: z,
                          selected: sel?.id == z.id,
                          inCart: cartVariantCounts[z.id] ?? 0,
                          onTap: z.available
                              ? () => setState(() => _selectedSize = (sel?.id == z.id) ? null : z)
                              : null,
                        ),
                    ],
                  ),
                ],
                if (d.description != null) ...[
                  const SizedBox(height: 8),
                  Text(d.description!, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: c.muted, height: 1.4)),
                ],
              ]),
            ),
            const SizedBox(width: 14),
            SizedBox(
              width: 124,
              height: d.hasSizes ? 140 : 136,
              child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: SizedBox(width: 124, height: 116, child: FoodImage(d.imageUrl, iconSize: 30, cacheWidth: 300, cacheHeight: 280)),
                ),
                Positioned(bottom: 0, child: DishAddButton(dish: d, selectedSize: sel)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _SizePill extends StatelessWidget {
  final DishSize size;
  final bool selected;
  final int inCart;
  final VoidCallback? onTap;
  const _SizePill({required this.size, required this.selected, required this.inCart, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final avail = size.available;
    final label = avail
        ? '${size.name} ${_price(size.price)}${inCart > 0 ? ' ×$inCart' : ''}'
        : '${size.name} (sold out)';
    return Semantics(
      button: avail,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: selected ? c.accentSoft : (avail ? c.surface : c.page),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: selected ? Food.flame : (inCart > 0 ? Food.flame.withValues(alpha: 0.45) : c.line),
              width: selected ? 1.35 : 0.9,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: !avail ? c.faint : (selected ? (c.isDark ? Brand.saffronLight : Food.ember) : c.ink),
            ),
          ),
        ),
      ),
    );
  }
}

/// A dish on offer, for the "Deals" carousel: photo, discount, name, restaurant, price, ADD.
class OfferDishCard extends StatelessWidget {
  final Dish dish;
  final VoidCallback onTap;
  const OfferDishCard({super.key, required this.dish, required this.onTap});

  static const width = 168.0;
  static const height = 276.0;

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final d = dish;
    return RepaintBoundary(
      child: SizedBox(
        width: width,
        child: Material(
          color: c.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: c.line)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                height: 128,
                width: width,
                child: Stack(fit: StackFit.expand, children: [
                  FoodImage(d.imageUrl, cacheWidth: 360, cacheHeight: 280),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: OfferTag('${d.hasSizes ? 'UP TO ' : ''}${d.discountPercent}% OFF', fontSize: 11.5),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(5)),
                      child: VegMark(d.foodType, size: 13),
                    ),
                  ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(d.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: c.ink, height: 1.25)),
                  const SizedBox(height: 2),
                  Text(d.restaurantName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: c.muted)),
                ]),
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 10, 12),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      if (!d.hasSizes)
                        Text(_price(d.mrp), style: TextStyle(fontSize: 11.5, color: c.faint, decoration: TextDecoration.lineThrough)),
                      Text(
                        d.hasSizes ? 'from ${_price(d.startingPrice)}' : _price(d.price),
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: c.ink),
                      ),
                    ]),
                  ),
                  DishAddButton(dish: d, compact: true),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
