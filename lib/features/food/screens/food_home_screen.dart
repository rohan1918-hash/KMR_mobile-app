import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_config/app_config.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/pixel_buddies.dart';
import '../../../core/widgets/vr_skeletons.dart';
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

/// Food home: Obsidian-warm header with Grocery | Food switch and search, cravings,
/// offers and restaurant feed.
class FoodHomeScreen extends ConsumerWidget {
  const FoodHomeScreen({super.key});

  void _openRestaurant(BuildContext context, int id) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => RestaurantScreen(restaurantId: id)));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.vr;
    final home = ref.watch(foodHomeProvider);
    final filter = ref.watch(foodFilterProvider);

    return Scaffold(
      backgroundColor: Food.creamOf(c),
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
                  title: "Couldn't load restaurants",
                  message: apiMessage(e),
                  actionLabel: 'Retry',
                  onAction: () => ref.invalidate(foodHomeProvider),
                  isError: true,
                ),
              ),
            ],
            data: (h) => h.restaurants.isEmpty
                ? [const SliverFillRemaining(hasScrollBody: false, child: _ComingSoon())]
                : [
                    if (h.categories.any((cat) => cat.dishCount > 0))
                      SliverToBoxAdapter(child: _Cravings(categories: h.categories.where((cat) => cat.dishCount > 0).toList())),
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
    final c = context.vr;
    Widget list(List<Restaurant> rs) => SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          sliver: SliverList.separated(
            addRepaintBoundaries: true,
            addAutomaticKeepAlives: false,
            itemCount: rs.length,
            separatorBuilder: (_, _) => const SizedBox(height: 18),
            itemBuilder: (_, i) => RestaurantCard(restaurant: rs[i], onTap: () => _openRestaurant(context, rs[i].id)),
          ),
        );
    Widget title(int n) => SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            child: Text(n == 1 ? '1 restaurant' : '$n restaurants',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.muted, letterSpacing: 0.2)),
          ),
        );

    if (!filter.any) return [title(h.restaurants.length), list(h.restaurants)];
    final filtered = ref.watch(filteredRestaurantsProvider(filter));
    return filtered.when(
      loading: () {
        // Keep matching already-loaded restaurants visible immediately while server refreshes
        // so category / filter switches never flash a blank spinner.
        final instant = h.restaurants.where((r) {
          if (filter.categoryId != null && !r.categoryIds.contains(filter.categoryId)) return false;
          if (filter.veg && !r.pureVeg) return false;
          if (filter.offers && r.offerCount <= 0 && r.bestDiscount <= 0) return false;
          return true;
        }).toList();
        return [
          const SliverToBoxAdapter(child: LinearProgressIndicator(minHeight: 2, color: Food.flame, backgroundColor: Colors.transparent)),
          if (instant.isNotEmpty) ...[title(instant.length), list(instant)],
        ];
      },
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

class _FoodHeader extends ConsumerWidget {
  const _FoodHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.vr;
    final signedIn = ref.watch(authProvider).valueOrNull != null;
    final unread = signedIn ? (ref.watch(unreadCountProvider).valueOrNull ?? 0) : 0;
    final List<AddressModel> addresses =
        signedIn ? (ref.watch(addressProvider).valueOrNull ?? const <AddressModel>[]) : const <AddressModel>[];
    final def = addresses.isEmpty ? null : addresses.firstWhere((a) => a.isDefault, orElse: () => addresses.first);
    ref.watch(appConfigProvider);
    final areaName = ServiceArea.current?.name ?? '';
    final place = def == null
        ? (signedIn ? 'Add a delivery address' : (areaName.isNotEmpty ? areaName : 'Select location'))
        : [def.addressLine2, def.city].whereType<String>().where((s) => s.isNotEmpty).join(', ');

    return Container(
      decoration: const BoxDecoration(
        gradient: Food.night,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Stack(children: [
        Positioned(
          right: -60,
          top: -40,
          child: Container(
            width: 240,
            height: 240,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [Food.flame.withValues(alpha: 0.36), Colors.transparent]),
            ),
          ),
        ),
        Positioned(
          left: -40,
          bottom: -50,
          child: Container(
            width: 180,
            height: 180,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [Brand.saffronBright.withValues(alpha: 0.22), Colors.transparent]),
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
                _FrostedNightPill(
                  child: IconButton(
                    tooltip: 'Notifications',
                    constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
                    padding: EdgeInsets.zero,
                    icon: Badge(
                      isLabelVisible: unread > 0,
                      backgroundColor: Food.flame,
                      label: Text(unread > 9 ? '9+' : '$unread'),
                      child: const Icon(Icons.notifications_none_rounded, color: Colors.white, size: 20),
                    ),
                    onPressed: () => signedIn
                        ? Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()))
                        : context.push('/login'),
                  ),
                ),
              ]),
              const SizedBox(height: 10),
              const ModeSwitch(onDark: true),
              const SizedBox(height: 16),
              InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: signedIn ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddressListScreen())) : null,
                child: _FrostedNightPill(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.location_on_rounded, size: 15, color: Brand.saffronLight),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text('Deliver to $place',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
                    ),
                    if (signedIn) const Icon(Icons.keyboard_arrow_down_rounded, size: 17, color: Colors.white),
                  ]),
                ),
              ),
              const SizedBox(height: 12),
              const Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Text("Hungry? Let's fix that.",
                        style: TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w900, height: 1.15, letterSpacing: -0.6)),
                  ),
                  SizedBox(width: 10),
                  PixelBuddyView(kind: PixelBuddyKind.pizzaBuddy, size: 34, interactive: false),
                ],
              ),
              const SizedBox(height: 4),
              Text('Fresh from the best kitchens near you', style: TextStyle(color: Colors.white.withValues(alpha: 0.78), fontSize: 13)),
              const SizedBox(height: 16),
              Material(
                color: c.isDark ? c.card : Colors.white,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => ref.read(homeTabProvider.notifier).state = 1,
                  child: Container(
                    height: 50,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(children: [
                      Icon(Icons.search_rounded, color: Food.flameOf(c), size: 21),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text('Search biryani, wazwan, restaurants…',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: c.muted, fontSize: 14)),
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

class _FrostedNightPill extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  const _FrostedNightPill({required this.child, this.padding});

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.13),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white.withValues(alpha: 0.24), width: 0.85),
        ),
        child: child,
      );
}

class _Cravings extends ConsumerWidget {
  final List<FoodCategory> categories;
  const _Cravings({required this.categories});

  static const _tints = [
    [Color(0xFFFFE4D6), Color(0xFFFFC7B0)],
    [Color(0xFFFFF1CF), Color(0xFFFFDE8A)],
    [Color(0xFFFFE0EC), Color(0xFFFFC2D8)],
    [Color(0xFFE3F6E8), Color(0xFFBDE8C9)],
    [Color(0xFFF3ECE0), Color(0xFFE4D5BC)],
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.vr;
    final selected = ref.watch(foodFilterProvider).categoryId;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 12),
        child: Text("What's on your mind?",
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: c.ink, letterSpacing: -0.3)),
      ),
      SizedBox(
        height: 122,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: categories.length,
          separatorBuilder: (_, _) => const SizedBox(width: 14),
          itemBuilder: (_, i) {
            final cat = categories[i];
            final on = selected == cat.id;
            final tint = _tints[i % _tints.length];
            return Semantics(
              button: true,
              selected: on,
              label: cat.name,
              excludeSemantics: true,
              child: GestureDetector(
                onTap: () {
                  final f = ref.read(foodFilterProvider);
                  ref.read(foodFilterProvider.notifier).state = on ? f.copyWith(clearCategory: true) : f.copyWith(categoryId: cat.id);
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
                        gradient: LinearGradient(
                          colors: c.isDark ? [c.surface, c.accentTile] : tint,
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        border: Border.all(color: on ? Food.flame : c.card, width: on ? 3 : 2),
                        boxShadow: on ? [BoxShadow(color: Food.flame.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 4))] : null,
                      ),
                      alignment: Alignment.center,
                      child: Text(cat.emoji ?? '🍽️', style: const TextStyle(fontSize: 32)),
                    ),
                    const SizedBox(height: 7),
                    Text(cat.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          height: 1.2,
                          fontSize: 11.5,
                          fontWeight: on ? FontWeight.w800 : FontWeight.w600,
                          color: on ? (c.isDark ? Brand.saffronLight : Food.ember) : c.inkSoft,
                        )),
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
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -0.3)),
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
    final c = context.vr;
    final category = categories.where((cat) => cat.id == filter.categoryId).firstOrNull;
    return Consumer(builder: (context, ref, _) {
      void set(FoodFilter f) => ref.read(foodFilterProvider.notifier).state = f;
      return Container(
        height: maxExtent,
        color: Food.creamOf(c),
        alignment: Alignment.centerLeft,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          children: [
            _chip(
              context,
              label: 'Veg only',
              leading: const VegMark(FoodType.veg, size: 13),
              on: filter.veg,
              onTap: () => set(filter.copyWith(veg: !filter.veg)),
            ),
            const SizedBox(width: 8),
            _chip(
              context,
              label: 'Offers',
              leading: const Text('🔥', style: TextStyle(fontSize: 12)),
              on: filter.offers,
              onTap: () => set(filter.copyWith(offers: !filter.offers)),
            ),
            if (category != null) ...[
              const SizedBox(width: 8),
              _chip(
                context,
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
                style: TextButton.styleFrom(
                    foregroundColor: c.isDark ? Brand.saffronLight : Food.ember,
                    padding: const EdgeInsets.symmetric(horizontal: 10)),
                child: const Text('Clear all', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ],
        ),
      );
    });
  }

  Widget _chip(BuildContext context,
      {required String label, Widget? leading, Widget? trailing, required bool on, required VoidCallback onTap}) {
    final c = context.vr;
    return Semantics(
      button: true,
      selected: on,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            gradient: on ? Food.sunset : null,
            color: on ? null : c.card,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: on ? Colors.transparent : c.line),
          ),
          alignment: Alignment.center,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (leading != null) ...[leading, const SizedBox(width: 6)],
            Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: on ? Colors.white : c.inkSoft)),
            if (trailing != null) ...[const SizedBox(width: 4), trailing],
          ]),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _FilterBar old) => old.filter != filter || old.categories != categories;
}

class _ComingSoon extends ConsumerWidget {
  const _ComingSoon();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.vr;
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 36, 28, 36),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
          width: 118,
          height: 118,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Food.peachOf(c),
            border: Border.all(color: Food.flameOf(c).withValues(alpha: 0.24), width: 1.2),
          ),
          alignment: Alignment.center,
          child: const PixelBuddyView(kind: PixelBuddyKind.pizzaBuddy, size: 78),
        ),
        const SizedBox(height: 22),
        Text('Restaurants are on their way',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: c.ink, letterSpacing: -0.3)),
        const SizedBox(height: 8),
        Text(
          "We're bringing the best kitchens in your area to Valley Rush. Meanwhile, your groceries are a tap away.",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13.5, color: c.muted, height: 1.5),
        ),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: () => ref.read(appModeProvider.notifier).set(AppMode.grocery),
          icon: const Icon(Icons.shopping_basket_rounded),
          label: const Text('Shop groceries'),
        ),
      ]),
    );
  }
}

class _FoodSkeleton extends StatelessWidget {
  const _FoodSkeleton();
  @override
  Widget build(BuildContext context) => VrShimmer(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              for (var i = 0; i < 4; i++) ...[
                const VrSkeletonBox(width: 70, height: 70, radius: 35),
                const SizedBox(width: 14),
              ],
            ]),
            const SizedBox(height: 24),
            for (var i = 0; i < 2; i++) ...[
              const VrSkeletonBox(height: 230, radius: 22),
              const SizedBox(height: 18),
            ],
          ]),
        ),
      );
}
