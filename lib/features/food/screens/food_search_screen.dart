import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_error.dart';
import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/pixel_buddies.dart';
import '../../../core/widgets/vr_skeletons.dart';
import '../models/food_models.dart';
import '../providers/food_providers.dart';
import '../widgets/food_widgets.dart';
import 'restaurant_screen.dart';

/// Search the Food side: dishes and restaurants.
class FoodSearchScreen extends ConsumerStatefulWidget {
  const FoodSearchScreen({super.key});
  @override
  ConsumerState<FoodSearchScreen> createState() => _FoodSearchScreenState();
}

class _FoodSearchScreenState extends ConsumerState<FoodSearchScreen> {
  final _q = TextEditingController();
  Timer? _debounce;
  String _query = '';

  @override
  void dispose() {
    _q.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _query = v.trim());
    });
  }

  void _search(String v) {
    _q.text = v;
    _q.selection = TextSelection.collapsed(offset: v.length);
    setState(() => _query = v);
  }

  void _openRestaurant(int id) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => RestaurantScreen(restaurantId: id)));

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Scaffold(
      backgroundColor: c.page,
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _q,
              onChanged: _onChanged,
              onSubmitted: (v) => setState(() => _query = v.trim()),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search dishes or restaurants',
                prefixIcon: const Icon(Icons.search_rounded, color: Food.flame),
                suffixIcon: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _q,
                  builder: (_, val, _) => val.text.isEmpty
                      ? const SizedBox.shrink()
                      : IconButton(
                          tooltip: 'Clear',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => _search(''),
                        ),
                ),
                filled: true,
                fillColor: c.card,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: c.line)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: c.line)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Food.flame, width: 1.4)),
              ),
            ),
          ),
          Expanded(child: _query.length < 2 ? _suggestions() : _results()),
        ]),
      ),
    );
  }

  Widget _suggestions() {
    final c = context.vr;
    final home = ref.watch(foodHomeProvider).valueOrNull;
    final cats = home?.categories.where((cat) => cat.dishCount > 0).toList() ?? const [];
    final list = cats.isNotEmpty ? cats : (home?.categories ?? const <FoodCategory>[]);
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      AppCard(
        radius: 18,
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Food.peachOf(c),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: const PixelBuddyView(kind: PixelBuddyKind.pizzaBuddy, size: 42),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('What are you craving?', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: c.ink)),
              const SizedBox(height: 2),
              Text('Tap any dish category below to jump straight to open kitchens.',
                  style: TextStyle(fontSize: 12, color: c.muted, height: 1.35)),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 16),
      Text("Craving something?", style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: c.ink)),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 10, children: [
        for (final cat in list)
          ActionChip(
            onPressed: () => _search(cat.name),
            avatar: Text(cat.emoji ?? '🍽️', style: const TextStyle(fontSize: 16)),
            label: Text(cat.name),
            labelStyle: TextStyle(fontWeight: FontWeight.w700, color: c.inkSoft),
            backgroundColor: c.card,
            side: BorderSide(color: c.line, width: 0.85),
            shape: const StadiumBorder(),
          ),
      ]),
    ]);
  }

  Widget _results() {
    final c = context.vr;
    final r = ref.watch(foodSearchProvider(_query));
    return r.when(
      loading: () => const VrListSkeleton(count: 5, itemHeight: 88),
      error: (e, _) => EmptyState(icon: Icons.wifi_off_rounded, title: "Search didn't work", message: apiMessage(e), isError: true),
      data: (res) => res.isEmpty
          ? EmptyState(
              icon: Icons.search_off_rounded,
              title: 'Nothing for "$_query"',
              message: 'Try a dish like biryani or kebab, or a restaurant name.')
          : CustomScrollView(
              slivers: [
                if (res.restaurants.isNotEmpty) ...[
                  SliverToBoxAdapter(child: _heading(context, 'Restaurants')),
                  SliverList.builder(
                    addRepaintBoundaries: true,
                    addAutomaticKeepAlives: false,
                    itemCount: res.restaurants.length,
                    itemBuilder: (_, i) {
                      final x = res.restaurants[i];
                      return _RestaurantRow(restaurant: x, onTap: () => _openRestaurant(x.id));
                    },
                  ),
                ],
                if (res.dishes.isNotEmpty) ...[
                  SliverToBoxAdapter(child: _heading(context, 'Dishes')),
                  SliverList.separated(
                    addRepaintBoundaries: true,
                    addAutomaticKeepAlives: false,
                    itemCount: res.dishes.length,
                    separatorBuilder: (_, _) => Divider(height: 1, indent: 16, endIndent: 16, color: c.line),
                    itemBuilder: (_, i) {
                      final d = res.dishes[i];
                      return DishRow(dish: d, showRestaurant: true, onTap: () => _openRestaurant(d.restaurantId));
                    },
                  ),
                ],
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
    );
  }

  Widget _heading(BuildContext context, String t) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
        child: Text(t.toUpperCase(),
            style: TextStyle(fontSize: 11.5, letterSpacing: 1, fontWeight: FontWeight.w800, color: context.vr.muted)),
      );
}

class _RestaurantRow extends StatelessWidget {
  final Restaurant restaurant;
  final VoidCallback onTap;
  const _RestaurantRow({required this.restaurant, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final r = restaurant;
    return RepaintBoundary(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(width: 64, height: 64, child: RestaurantCover(r, initialSize: 28, cacheWidth: 160)),
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: c.ink)),
              const SizedBox(height: 3),
              Row(children: [
                const Icon(Icons.star_rounded, size: 15, color: Food.leaf),
                Text(r.rating <= 0 ? ' New' : ' ${r.rating.toStringAsFixed(1)}',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: c.inkSoft)),
                if (r.eta.trim().isNotEmpty) Text('  ·  ${r.eta}', style: TextStyle(fontSize: 12.5, color: c.muted)),
                if (!r.open) const Text('  ·  Closed', style: TextStyle(fontSize: 12.5, color: Brand.danger, fontWeight: FontWeight.w600)),
              ]),
              if (r.cuisines != null)
                Text(r.cuisines!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: c.muted)),
            ]),
          ),
          if (r.bestDiscount > 0) OfferTag('${r.bestDiscount}% OFF', fontSize: 10.5),
        ]),
        ),
      ),
    );
  }
}
