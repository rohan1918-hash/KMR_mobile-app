import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_error.dart';
import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../models/food_models.dart';
import '../providers/food_providers.dart';
import '../widgets/food_widgets.dart';
import 'restaurant_screen.dart';

/// Search the Food side: dishes ("chicken biryani") and restaurants. Before typing,
/// the kinds of dish on offer right now are one tap away.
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
    return Scaffold(
      backgroundColor: Colors.white,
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
                suffixIcon: _q.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => _search(''),
                      ),
                filled: true,
                fillColor: Food.cream,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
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
    final home = ref.watch(foodHomeProvider).valueOrNull;
    final cats = home?.categories.where((c) => c.dishCount > 0).toList() ?? const [];
    final list = cats.isNotEmpty ? cats : (home?.categories ?? const <FoodCategory>[]);
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      const Text('Craving something?', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Brand.ink)),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 10, children: [
        for (final c in list)
          ActionChip(
            onPressed: () => _search(c.name),
            avatar: Text(c.emoji ?? '🍽️', style: const TextStyle(fontSize: 16)),
            label: Text(c.name),
            labelStyle: const TextStyle(fontWeight: FontWeight.w700, color: Brand.inkSoft),
            backgroundColor: Food.cream,
            side: const BorderSide(color: Food.peach),
            shape: const StadiumBorder(),
          ),
      ]),
    ]);
  }

  Widget _results() {
    final r = ref.watch(foodSearchProvider(_query));
    return r.when(
      loading: () => const Center(child: CircularProgressIndicator(color: Food.flame)),
      error: (e, _) => EmptyState(icon: Icons.wifi_off_rounded, title: 'Search didn\'t work', message: apiMessage(e)),
      data: (res) => res.isEmpty
          ? EmptyState(
              icon: Icons.search_off_rounded,
              title: 'Nothing for "$_query"',
              message: 'Try a dish like biryani or kebab, or a restaurant name.')
          : ListView(padding: const EdgeInsets.only(bottom: 24), children: [
              if (res.restaurants.isNotEmpty) ...[
                _heading('Restaurants'),
                for (final x in res.restaurants) _RestaurantRow(restaurant: x, onTap: () => _openRestaurant(x.id)),
              ],
              if (res.dishes.isNotEmpty) ...[
                _heading('Dishes'),
                for (final d in res.dishes) ...[
                  DishRow(dish: d, showRestaurant: true, onTap: () => _openRestaurant(d.restaurantId)),
                  const Divider(height: 1, indent: 16, endIndent: 16, color: Brand.line),
                ],
              ],
            ]),
    );
  }

  Widget _heading(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
        child: Text(t.toUpperCase(),
            style: const TextStyle(fontSize: 11.5, letterSpacing: 1, fontWeight: FontWeight.w800, color: Brand.muted)),
      );
}

class _RestaurantRow extends StatelessWidget {
  final Restaurant restaurant;
  final VoidCallback onTap;
  const _RestaurantRow({required this.restaurant, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final r = restaurant;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(width: 64, height: 64, child: RestaurantCover(r, initialSize: 28)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: Brand.ink)),
              const SizedBox(height: 3),
              Row(children: [
                const Icon(Icons.star_rounded, size: 15, color: Food.leaf),
                Text(r.rating <= 0 ? ' New' : ' ${r.rating.toStringAsFixed(1)}',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Brand.inkSoft)),
                Text('  ·  ${r.eta}', style: const TextStyle(fontSize: 12.5, color: Brand.muted)),
                if (!r.open) const Text('  ·  Closed', style: TextStyle(fontSize: 12.5, color: Brand.danger, fontWeight: FontWeight.w600)),
              ]),
              if (r.cuisines != null)
                Text(r.cuisines!, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: Brand.muted)),
            ]),
          ),
          if (r.bestDiscount > 0) OfferTag('${r.bestDiscount}% OFF', fontSize: 10.5),
        ]),
      ),
    );
  }
}
