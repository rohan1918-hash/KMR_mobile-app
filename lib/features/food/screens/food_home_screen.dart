import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/network/api_error.dart';
import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../address/models/address_model.dart';
import '../../address/providers/address_provider.dart';
import '../../address/screens/address_list_screen.dart';
import '../../auth/providers/auth_provider.dart';
import '../../home/screens/home_screen.dart' show homeTabProvider;
import '../../notifications/screens/notifications_screen.dart';
import '../models/food_models.dart';
import '../providers/food_providers.dart';
import '../widgets/food_widgets.dart';
import '../widgets/mode_switch.dart';
import 'restaurant_screen.dart';

/// The Food side's home: a warm header with the Grocery | Food switch and search,
/// "What's on your mind?" food categories, dishes on offer, then every restaurant
/// (open first, biggest offer first) with Veg only / Offers filters.
class FoodHomeScreen extends ConsumerWidget {
  const FoodHomeScreen({super.key});

  void _openRestaurant(BuildContext context, int id) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => RestaurantScreen(restaurantId: id)));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final home = ref.watch(foodHomeProvider);
    final filter = ref.watch(foodFilterProvider);

    return Scaffold(
      backgroundColor: Food.cream,
      body: RefreshIndicator(
        color: Food.flame,
        onRefresh: () async {
          ref.invalidate(foodHomeProvider);
          ref.invalidate(filteredRestaurantsProvider);
          await ref.read(foodHomeProvider.future).catchError((_) => const FoodHome());
        },
        child: CustomScrollView(slivers: [
          const SliverToBoxAdapter(child: _FoodHeader()),
          ...home.when(
            loading: () => [const SliverToBoxAdapter(child: _FoodSkeleton())],
            error: (e, _) => [
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: isOffline(e) ? Icons.wifi_off_rounded : Icons.restaurant_rounded,
                  title: 'Couldn\'t load restaurants',
                  message: apiMessage(e),
                  actionLabel: 'Retry',
                  onAction: () => ref.invalidate(foodHomeProvider),
                ),
              ),
            ],
            data: (h) => h.restaurants.isEmpty
                ? [const SliverFillRemaining(hasScrollBody: false, child: _ComingSoon())]
                : [
                    if (h.categories.any((c) => c.dishCount > 0))
                      SliverToBoxAdapter(child: _Cravings(categories: h.categories.where((c) => c.dishCount > 0).toList())),
                    if (h.offers.isNotEmpty && !filter.any)
                      SliverToBoxAdapter(child: _Deals(offers: h.offers, onRestaurant: (id) => _openRestaurant(context, id))),
                    SliverPersistentHeader(pinned: true, delegate: _FilterBar(filter: filter, categories: h.categories)),
                    ..._restaurantList(context, ref, h, filter),
                    const SliverToBoxAdapter(child: SizedBox(height: 32)),
                  ],
          ),
        ]),
      ),
    );
  }

  List<Widget> _restaurantList(BuildContext context, WidgetRef ref, FoodHome h, FoodFilter filter) {
    Widget list(List<Restaurant> rs) => SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          sliver: SliverList.separated(
            itemCount: rs.length,
            separatorBuilder: (_, _) => const SizedBox(height: 18),
            itemBuilder: (_, i) => RestaurantCard(restaurant: rs[i], onTap: () => _openRestaurant(context, rs[i].id)),
          ),
        );
    Widget title(int n) => SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            child: Text(n == 1 ? '1 restaurant' : '$n restaurants',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Brand.muted, letterSpacing: .2)),
          ),
        );

    if (!filter.any) return [title(h.restaurants.length), list(h.restaurants)];
    final filtered = ref.watch(filteredRestaurantsProvider(filter));
    return filtered.when(
      loading: () => [
        const SliverToBoxAdapter(
            child: Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: Food.flame)))),
      ],
      error: (e, _) => [SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.all(24), child: Text(apiMessage(e))))],
      data: (rs) => rs.isEmpty
          ? [
              SliverToBoxAdapter(
                child: EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'No restaurants match',
                  message: 'Try another dish or clear the filters.',
                  actionLabel: 'Clear filters',
                  onAction: () => ref.read(foodFilterProvider.notifier).state = const FoodFilter(),
                ),
              ),
            ]
          : [title(rs.length), list(rs)],
    );
  }
}

// ── Header ──────────────────────────────────────────────────────────────────

class _FoodHeader extends ConsumerWidget {
  const _FoodHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedIn = ref.watch(authProvider).valueOrNull != null;
    final unread = signedIn ? (ref.watch(unreadCountProvider).valueOrNull ?? 0) : 0;
    final List<AddressModel> addresses =
        signedIn ? (ref.watch(addressProvider).valueOrNull ?? const <AddressModel>[]) : const <AddressModel>[];
    final def = addresses.isEmpty ? null : addresses.firstWhere((a) => a.isDefault, orElse: () => addresses.first);
    final place = def == null
        ? (signedIn ? 'Add a delivery address' : 'Bandipora')
        : [def.addressLine2, def.city].whereType<String>().where((s) => s.isNotEmpty).join(', ');

    return Container(
      decoration: const BoxDecoration(
        gradient: Food.night,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Stack(children: [
        // Soft glows for depth.
        Positioned(
          right: -60,
          top: -40,
          child: Container(
            width: 220,
            height: 220,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [Food.flame.withValues(alpha: .55), Colors.transparent]),
            ),
          ),
        ),
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const VrLogo(height: 28, onDark: true),
                const Spacer(),
                IconButton(
                  tooltip: 'Notifications',
                  icon: Badge(
                    isLabelVisible: unread > 0,
                    backgroundColor: Food.flame,
                    label: Text(unread > 9 ? '9+' : '$unread'),
                    child: const Icon(Icons.notifications_none_rounded, color: Colors.white),
                  ),
                  onPressed: () => signedIn
                      ? Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()))
                      : context.push('/login'),
                ),
              ]),
              const SizedBox(height: 10),
              const ModeSwitch(onDark: true),
              const SizedBox(height: 18),
              InkWell(
                onTap: signedIn
                    ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddressListScreen()))
                    : null,
                child: Row(children: [
                  const Icon(Icons.location_on_rounded, size: 17, color: Color(0xFFFFB199)),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text('Deliver to $place',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                  ),
                  if (signedIn) const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: Colors.white),
                ]),
              ),
              const SizedBox(height: 8),
              const Text('Hungry? Let\'s fix that.',
                  style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900, height: 1.15, letterSpacing: -.6)),
              const SizedBox(height: 4),
              Text('Fresh from the best kitchens near you',
                  style: TextStyle(color: Colors.white.withValues(alpha: .75), fontSize: 13.5)),
              const SizedBox(height: 16),
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => ref.read(homeTabProvider.notifier).state = 1,   // the Search tab
                  child: Container(
                    height: 52,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: const Row(children: [
                      Icon(Icons.search_rounded, color: Food.flame, size: 22),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text('Search biryani, wazwan, restaurants…',
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: Brand.faint, fontSize: 14)),
                      ),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

// ── What's on your mind? ────────────────────────────────────────────────────

class _Cravings extends ConsumerWidget {
  final List<FoodCategory> categories;
  const _Cravings({required this.categories});

  static const _tints = [
    [Color(0xFFFFE4D6), Color(0xFFFFC7B0)],
    [Color(0xFFFFE0EC), Color(0xFFFFC2D8)],
    [Color(0xFFFFF1CF), Color(0xFFFFDE8A)],
    [Color(0xFFE3F6E8), Color(0xFFBDE8C9)],
    [Color(0xFFEDE5FF), Color(0xFFD5C6FF)],
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(foodFilterProvider).categoryId;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Padding(
        padding: EdgeInsets.fromLTRB(16, 22, 16, 12),
        child: Text('What\'s on your mind?',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Brand.ink, letterSpacing: -.3)),
      ),
      SizedBox(
        height: 122,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: categories.length,
          separatorBuilder: (_, _) => const SizedBox(width: 14),
          itemBuilder: (_, i) {
            final c = categories[i];
            final on = selected == c.id;
            final tint = _tints[i % _tints.length];
            return Semantics(
              button: true,
              selected: on,
              label: c.name,
              excludeSemantics: true,
              child: GestureDetector(
                onTap: () {
                  final f = ref.read(foodFilterProvider);
                  ref.read(foodFilterProvider.notifier).state =
                      on ? f.copyWith(clearCategory: true) : f.copyWith(categoryId: c.id);
                },
                child: SizedBox(
                  width: 82,
                  child: Column(children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: tint, begin: Alignment.topLeft, end: Alignment.bottomRight),
                        border: Border.all(color: on ? Food.flame : Colors.white, width: on ? 3 : 2),
                        boxShadow: on
                            ? [BoxShadow(color: Food.flame.withValues(alpha: .35), blurRadius: 12, offset: const Offset(0, 4))]
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: Text(c.emoji ?? '🍽️', style: const TextStyle(fontSize: 32)),
                    ),
                    const SizedBox(height: 7),
                    Text(c.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            height: 1.2,
                            fontSize: 11.5,
                            fontWeight: on ? FontWeight.w800 : FontWeight.w600,
                            color: on ? Food.ember : Brand.inkSoft)),
                  ]),
                ),
              ),
            );
          },
        ),
      ),
    ]);
  }
}

// ── Deals ───────────────────────────────────────────────────────────────────

class _Deals extends StatelessWidget {
  final List<Dish> offers;
  final ValueChanged<int> onRestaurant;
  const _Deals({required this.offers, required this.onRestaurant});

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 12),
          child: Row(children: [
            ShaderMask(
              shaderCallback: (r) => Food.sunset.createShader(r),
              child: const Text('Deals of the day',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -.3)),
            ),
            const SizedBox(width: 6),
            const Text('🔥', style: TextStyle(fontSize: 18)),
          ]),
        ),
        SizedBox(
          height: OfferDishCard.height,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: offers.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, i) => OfferDishCard(dish: offers[i], onTap: () => onRestaurant(offers[i].restaurantId)),
          ),
        ),
      ]);
}

// ── Filters (pinned) ────────────────────────────────────────────────────────

class _FilterBar extends SliverPersistentHeaderDelegate {
  final FoodFilter filter;
  final List<FoodCategory> categories;
  _FilterBar({required this.filter, required this.categories});

  @override
  double get minExtent => 64;
  @override
  double get maxExtent => 64;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final category = categories.where((c) => c.id == filter.categoryId).firstOrNull;
    return Consumer(builder: (context, ref, _) {
      void set(FoodFilter f) => ref.read(foodFilterProvider.notifier).state = f;
      return Container(
        height: maxExtent,
        color: Food.cream,
        alignment: Alignment.centerLeft,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          children: [
            _chip(
              label: 'Veg only',
              leading: const VegMark(FoodType.veg, size: 13),
              on: filter.veg,
              onTap: () => set(filter.copyWith(veg: !filter.veg)),
            ),
            const SizedBox(width: 8),
            _chip(
              label: 'Offers',
              leading: const Text('🔥', style: TextStyle(fontSize: 12)),
              on: filter.offers,
              onTap: () => set(filter.copyWith(offers: !filter.offers)),
            ),
            if (category != null) ...[
              const SizedBox(width: 8),
              _chip(
                label: category.name,
                trailing: const Icon(Icons.close_rounded, size: 15, color: Colors.white),
                on: true,
                onTap: () => set(filter.copyWith(clearCategory: true)),
              ),
            ],
            if (filter.any) ...[
              const SizedBox(width: 4),
              TextButton(
                onPressed: () => set(const FoodFilter()),
                style: TextButton.styleFrom(foregroundColor: Food.ember, padding: const EdgeInsets.symmetric(horizontal: 10)),
                child: const Text('Clear all', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ],
        ),
      );
    });
  }

  Widget _chip({required String label, Widget? leading, Widget? trailing, required bool on, required VoidCallback onTap}) =>
      Semantics(
        button: true,
        selected: on,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              gradient: on ? Food.sunset : null,
              color: on ? null : Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: on ? Colors.transparent : const Color(0xFFF0DED6)),
            ),
            alignment: Alignment.center,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (leading != null) ...[leading, const SizedBox(width: 6)],
              Text(label,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: on ? Colors.white : Brand.inkSoft)),
              if (trailing != null) ...[const SizedBox(width: 4), trailing],
            ]),
          ),
        ),
      );

  @override
  bool shouldRebuild(covariant _FilterBar old) => old.filter != filter || old.categories != categories;
}

// ── Empty & loading ─────────────────────────────────────────────────────────

class _ComingSoon extends ConsumerWidget {
  const _ComingSoon();
  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
        padding: const EdgeInsets.fromLTRB(28, 36, 28, 36),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 110,
            height: 110,
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: Food.sunset),
            alignment: Alignment.center,
            child: const Icon(Icons.restaurant_menu_rounded, color: Colors.white, size: 52),
          ),
          const SizedBox(height: 22),
          const Text('Restaurants are on their way',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Brand.ink, letterSpacing: -.3)),
          const SizedBox(height: 8),
          const Text('We\'re bringing the best kitchens in your area to Valley Rush. Meanwhile, your groceries are a tap away.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: Brand.muted, height: 1.5)),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () => ref.read(appModeProvider.notifier).set(AppMode.grocery),
            icon: const Icon(Icons.shopping_basket_rounded),
            label: const Text('Shop groceries'),
            style: OutlinedButton.styleFrom(foregroundColor: Brand.violet, side: const BorderSide(color: Brand.lilac)),
          ),
        ]),
      );
}

class _FoodSkeleton extends StatelessWidget {
  const _FoodSkeleton();
  @override
  Widget build(BuildContext context) => Shimmer.fromColors(
        baseColor: const Color(0xFFF6E9E2),
        highlightColor: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              for (var i = 0; i < 4; i++) ...[
                Container(width: 70, height: 70, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
                const SizedBox(width: 14),
              ],
            ]),
            const SizedBox(height: 24),
            for (var i = 0; i < 2; i++) ...[
              Container(height: 230, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22))),
              const SizedBox(height: 18),
            ],
          ]),
        ),
      );
}
