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

/// The Food side's look: warm and appetising next to the violet grocery side.
class Food {
  Food._();
  static const flame = Color(0xFFFF5A36);
  static const pink = Color(0xFFFF2E7E);
  static const ember = Color(0xFFE8431C);
  static const cream = Color(0xFFFFF7F2);
  static const peach = Color(0xFFFFE8DD);
  static const leaf = Color(0xFF1B9A4A);
  static const LinearGradient sunset = LinearGradient(
    colors: [flame, pink],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const LinearGradient night = LinearGradient(
    colors: [Color(0xFF2A0E2E), Color(0xFF5C1236), Color(0xFFB4233F)],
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
    final c = colorOf(type);
    return Semantics(
      label: switch (type!) { FoodType.veg => 'Veg', FoodType.nonVeg => 'Non-veg', FoodType.egg => 'Egg' },
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: c, width: 1.5),
          borderRadius: BorderRadius.circular(3),
        ),
        alignment: Alignment.center,
        child: type == FoodType.nonVeg
            ? Icon(Icons.change_history_rounded, size: size * .66, color: c)
            : Container(width: size * .46, height: size * .46, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
      ),
    );
  }
}

/// "30% OFF" on a hot gradient.
class OfferTag extends StatelessWidget {
  final String text;
  final double fontSize;
  const OfferTag(this.text, {super.key, this.fontSize = 11});
  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(horizontal: fontSize * .7, vertical: fontSize * .25),
        decoration: BoxDecoration(gradient: Food.sunset, borderRadius: BorderRadius.circular(7)),
        child: Text(text,
            style: TextStyle(color: Colors.white, fontSize: fontSize, fontWeight: FontWeight.w800, letterSpacing: .3, height: 1.25)),
      );
}

/// ★ 4.5 in a green pill.
class RatingPill extends StatelessWidget {
  final double rating;
  const RatingPill(this.rating, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(color: Food.leaf, borderRadius: BorderRadius.circular(8)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.star_rounded, color: Colors.white, size: 13),
          const SizedBox(width: 2),
          Text(rating <= 0 ? 'New' : rating.toStringAsFixed(1),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12, height: 1.2)),
        ]),
      );
}

/// A food photo, or a warm placeholder when there's none.
class FoodImage extends StatelessWidget {
  final String? url;
  final double iconSize;
  const FoodImage(this.url, {super.key, this.iconSize = 34});

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [Color(0xFFFFEDE3), Color(0xFFFFDCE8)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      alignment: Alignment.center,
      child: Icon(Icons.restaurant_rounded, size: iconSize, color: Food.flame.withValues(alpha: .45)),
    );
    if (url == null || url!.isEmpty) return placeholder;
    return CachedNetworkImage(
      imageUrl: url!,
      fit: BoxFit.cover,
      placeholder: (_, _) => placeholder,
      errorWidget: (_, _, _) => placeholder,
    );
  }
}

/// A restaurant's cover: its photo, or (no photo yet) a bold gradient with its initial.
class RestaurantCover extends StatelessWidget {
  final Restaurant restaurant;
  final double initialSize;
  const RestaurantCover(this.restaurant, {super.key, this.initialSize = 64});

  static const _palettes = [
    [Color(0xFFFF7A45), Color(0xFFFF2E7E)],
    [Color(0xFF7C3AED), Color(0xFFFF4D8D)],
    [Color(0xFFF59E0B), Color(0xFFEF4444)],
    [Color(0xFF10B981), Color(0xFF0EA5E9)],
    [Color(0xFFEC4899), Color(0xFF8B5CF6)],
  ];

  bool get hasPhoto => (restaurant.coverUrl ?? restaurant.logoUrl ?? '').isNotEmpty;

  @override
  Widget build(BuildContext context) {
    if (hasPhoto) return FoodImage(restaurant.coverUrl ?? restaurant.logoUrl);
    final p = _palettes[restaurant.id % _palettes.length];
    return Container(
      decoration: BoxDecoration(gradient: LinearGradient(colors: p, begin: Alignment.topLeft, end: Alignment.bottomRight)),
      child: Stack(fit: StackFit.expand, children: [
        Positioned(
          right: -30,
          top: -30,
          child: Icon(Icons.restaurant_rounded, size: initialSize * 2.6, color: Colors.white.withValues(alpha: .12)),
        ),
        Center(
          child: Text(
            restaurant.name.trim().isEmpty ? '?' : restaurant.name.trim()[0].toUpperCase(),
            style: TextStyle(color: Colors.white.withValues(alpha: .92), fontSize: initialSize, fontWeight: FontWeight.w900),
          ),
        ),
      ]),
    );
  }
}

/// A restaurant on the food home: a small photo beside its name, rating, time and
/// offer, then a slider of its dishes (the ones it picked, else its best) so the
/// card shows food rather than one big photo.
class RestaurantCard extends StatelessWidget {
  final Restaurant restaurant;
  final VoidCallback onTap;
  const RestaurantCard({super.key, required this.restaurant, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final r = restaurant;
    final card = Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 14, 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(width: 76, height: 76, child: RestaurantCover(r)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                      child: Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Brand.ink, letterSpacing: -.2)),
                    ),
                    const SizedBox(width: 8),
                    RatingPill(r.rating),
                  ]),
                  const SizedBox(height: 3),
                  Text(
                    [if (r.cuisines != null) r.cuisines!, r.eta].join('  ·  '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5, color: Brand.muted),
                  ),
                  const SizedBox(height: 7),
                  Wrap(spacing: 6, runSpacing: 6, children: [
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
                    if (r.dishCount > 0 && r.highlights.isEmpty)
                      Text('${r.dishCount} dishes', style: const TextStyle(fontSize: 12, color: Brand.muted)),
                  ]),
                ]),
              ),
            ]),
          ),
          if (r.highlights.isNotEmpty)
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
        ]),
      ),
    );
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 18, offset: Offset(0, 6))],
      ),
      child: r.open
          ? card
          : Stack(children: [
              ColorFiltered(
                colorFilter: const ColorFilter.matrix([
                  .33, .59, .11, 0, 0, .33, .59, .11, 0, 0, .33, .59, .11, 0, 0, 0, 0, 0, 1, 0,
                ]),
                child: Opacity(opacity: .75, child: card),
              ),
              Positioned(
                top: 12,
                right: 12,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: Brand.ink, borderRadius: BorderRadius.circular(20)),
                    child: const Text('Closed now', style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
            ]),
    );
  }
}

/// One dish on a restaurant's card: photo, veg mark, name and price.
class _HighlightTile extends StatelessWidget {
  final DishHighlight h;
  final VoidCallback onTap;
  const _HighlightTile(this.h, {required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 112,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(width: 112, height: 80, child: FoodImage(h.imageUrl, iconSize: 24)),
            ),
            const SizedBox(height: 6),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (h.foodType != null) ...[
                Padding(padding: const EdgeInsets.only(top: 2), child: VegMark(h.foodType!, size: 10)),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Text(h.name, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Brand.ink, height: 1.25)),
              ),
            ]),
            const Spacer(),
            Text(h.hasSizes ? 'from ${_price(h.price)}' : _price(h.price),
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Brand.ink)),
          ]),
        ),
      );
}

/// ADD → − 1 + for a dish, kept in step with the cart.
class DishAddButton extends ConsumerStatefulWidget {
  final Dish dish;
  final bool compact;
  const DishAddButton({super.key, required this.dish, this.compact = false});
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

  /// Dishes with sizes: pick one, then one more of it goes in the cart.
  Future<void> _addSize() async {
    final d = widget.dish;
    final size = await showModalBottomSheet<DishSize>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) => SizePicker(dish: d),
    );
    if (size == null || !mounted) return;
    final inCart = ref.read(cartProvider).valueOrNull?.items
            .where((i) => i.shopProductId == d.listingId && i.variantId == size.id).firstOrNull?.quantity ?? 0;
    await _set(inCart + 1, variantId: size.id);
  }

  /// One less of a dish with sizes: fine when one size is in the cart; with more, the cart says which.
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
    final d = widget.dish;
    final lines = ref.watch(cartProvider.select((c) =>
        c.valueOrNull?.items.where((i) => i.shopProductId == d.listingId).toList() ?? const <CartItemModel>[]));
    final qty = lines.fold<int>(0, (a, i) => a + i.quantity);
    final w = widget.compact ? 84.0 : 96.0, h = widget.compact ? 34.0 : 38.0;
    final shadow = [BoxShadow(color: Food.flame.withValues(alpha: .18), blurRadius: 10, offset: const Offset(0, 3))];

    if (!d.orderable) {
      return Container(
        width: w,
        height: h,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: Brand.page, borderRadius: BorderRadius.circular(12), border: Border.all(color: Brand.line)),
        child: Text(d.available ? 'Closed' : 'Sold out',
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Brand.faint)),
      );
    }
    if (qty == 0) {
      return Semantics(
        button: true,
        label: 'Add ${d.name}',
        excludeSemantics: true,
        child: GestureDetector(
          onTap: _busy ? null : () => d.hasSizes ? _addSize() : _set(1),
          child: Container(
            width: w,
            height: h,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Food.flame.withValues(alpha: .55), width: 1.3),
              boxShadow: shadow,
            ),
            child: _busy
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Food.flame))
                : const Text('ADD', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Food.ember, letterSpacing: .6)),
          ),
        ),
      );
    }
    return Container(
      width: w,
      height: h,
      decoration: BoxDecoration(gradient: Food.sunset, borderRadius: BorderRadius.circular(12), boxShadow: shadow),
      child: Row(children: [
        Expanded(
          child: InkResponse(
            onTap: _busy ? null : () => d.hasSizes ? _lessSized(lines) : _set(qty - 1),
            child: Semantics(label: 'One less', child: const Icon(Icons.remove_rounded, color: Colors.white, size: 18)),
          ),
        ),
        _busy
            ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : Text('$qty', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
        Expanded(
          child: InkResponse(
            onTap: _busy ? null : () => d.hasSizes ? _addSize() : _set(qty + 1),
            child: Semantics(label: 'One more', child: const Icon(Icons.add_rounded, color: Colors.white, size: 18)),
          ),
        ),
      ]),
    );
  }
}

String _price(double v) => rupees(v);

/// "Choose a size": each size with its price; sold-out sizes can't be picked.
class SizePicker extends StatelessWidget {
  final Dish dish;
  const SizePicker({super.key, required this.dish});

  @override
  Widget build(BuildContext context) {
    final d = dish;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            if (d.foodType != null) ...[VegMark(d.foodType!, size: 14), const SizedBox(width: 8)],
            Expanded(
              child: Text(d.name, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Brand.ink)),
            ),
          ]),
          const SizedBox(height: 4),
          const Text('Choose a size', style: TextStyle(fontSize: 13, color: Brand.muted)),
          const SizedBox(height: 12),
          for (final z in d.sizes)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: z.available ? Colors.white : Brand.page,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Brand.line)),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: z.available ? () => Navigator.pop(context, z) : null,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                    child: Row(children: [
                      Expanded(
                        child: Text(z.name,
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: z.available ? Brand.ink : Brand.faint)),
                      ),
                      if (!z.available)
                        const Text('Sold out', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Brand.faint))
                      else ...[
                        if (z.mrp > z.price) ...[
                          Text(_price(z.mrp),
                              style: const TextStyle(fontSize: 12.5, color: Brand.faint, decoration: TextDecoration.lineThrough)),
                          const SizedBox(width: 6),
                        ],
                        Text(_price(z.price), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Brand.ink)),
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

/// A dish in a menu: name, marks, price and offer on the left; photo with ADD on the right.
class DishRow extends StatelessWidget {
  final Dish dish;
  final bool showRestaurant;
  final VoidCallback? onTap;
  const DishRow({super.key, required this.dish, this.showRestaurant = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    final d = dish;
    return InkWell(
      onTap: onTap,
      child: Opacity(
        opacity: d.available ? 1 : .55,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  VegMark(d.foodType),
                  if (d.onOffer) ...[
                    const SizedBox(width: 8),
                    OfferTag('${d.hasSizes ? 'UP TO ' : ''}${d.discountPercent}% OFF', fontSize: 10),
                  ],
                ]),
                const SizedBox(height: 7),
                Text(d.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Brand.ink, height: 1.25)),
                if (showRestaurant)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(d.restaurantName,
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: Food.ember, fontWeight: FontWeight.w600)),
                  ),
                const SizedBox(height: 6),
                // Sizes: every size with its price, e.g. "Half ₹420 · Full ₹700".
                if (d.hasSizes)
                  Text(d.sizes.map((z) => '${z.name} ${_price(z.price)}${z.available ? '' : ' (sold out)'}').join('  ·  '),
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Brand.ink, height: 1.35))
                else
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(_price(d.price), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Brand.ink)),
                  if (d.onOffer) ...[
                    const SizedBox(width: 6),
                    Text(_price(d.mrp),
                        style: const TextStyle(fontSize: 13, color: Brand.faint, decoration: TextDecoration.lineThrough)),
                  ],
                ]),
                if (d.description != null) ...[
                  const SizedBox(height: 8),
                  Text(d.description!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: Brand.muted, height: 1.4)),
                ],
              ]),
            ),
            const SizedBox(width: 14),
            SizedBox(
              width: 124,
              height: 136,
              child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: SizedBox(width: 124, height: 116, child: FoodImage(d.imageUrl, iconSize: 30)),
                ),
                Positioned(bottom: 0, child: DishAddButton(dish: d)),
              ]),
            ),
          ]),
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
  static const height = 268.0;

  @override
  Widget build(BuildContext context) {
    final d = dish;
    return SizedBox(
      width: width,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              height: 128,
              width: width,
              child: Stack(fit: StackFit.expand, children: [
                FoodImage(d.imageUrl),
                Positioned(top: 10, left: 10, child: OfferTag('${d.hasSizes ? 'UP TO ' : ''}${d.discountPercent}% OFF', fontSize: 11.5)),
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(5)),
                    child: VegMark(d.foodType, size: 13),
                  ),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(d.name, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Brand.ink, height: 1.25)),
                const SizedBox(height: 2),
                Text(d.restaurantName, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5, color: Brand.muted)),
              ]),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 10, 12),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    // With sizes the offer may be on another size: no struck-out "from" price.
                    if (!d.hasSizes)
                      Text(_price(d.mrp),
                          style: const TextStyle(fontSize: 11.5, color: Brand.faint, decoration: TextDecoration.lineThrough)),
                    Text(d.hasSizes ? 'from ${_price(d.price)}' : _price(d.price), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Brand.ink)),
                  ]),
                ),
                DishAddButton(dish: d, compact: true),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
