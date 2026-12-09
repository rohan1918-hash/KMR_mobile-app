import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_config/app_config.dart';
import '../../../core/catalog_refresh.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/brand.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_responsive.dart';
import '../../../core/widgets/vr_skeletons.dart';
import '../../address/area_gate.dart';
import '../../address/models/address_model.dart';
import '../../address/providers/address_provider.dart';
import '../../address/screens/address_list_screen.dart';
import '../../auth/models/home_model.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/providers/home_provider.dart';
import '../../cart/providers/cart_provider.dart';
import '../../cart/screens/cart_screen.dart';
import '../../food/providers/food_providers.dart';
import '../../food/screens/food_home_screen.dart';
import '../../food/screens/food_search_screen.dart';
import '../../food/widgets/food_widgets.dart';
import '../../food/widgets/mode_switch.dart';
import '../../notifications/screens/notifications_screen.dart';
import '../../notifications/services/notification_service.dart';
import '../../orders/screens/order_detail_screen.dart';
import '../../profile/screens/profile_screen.dart';
import '../../search/models/product_query.dart';
import '../../wishlist/screens/wishlist_screen.dart';
import '../widgets/banner_slider.dart';
import '../widgets/category_grid.dart';
import '../widgets/home_sections.dart';
import '../widgets/product_card.dart';
import 'categories_screen.dart';
import 'collection_screen.dart';

/// Which bottom tab is showing (other screens can switch it, e.g. "See all").
final homeTabProvider = StateProvider<int>((ref) => 0);

/// Back to the Home tab from anywhere ("Shop now", "Continue shopping").
void goShopping(BuildContext context, WidgetRef ref) {
  ref.read(homeTabProvider.notifier).state = 0;
  context.go('/home');
}

// ── Root shell ───────────────────────────────────────────────────────────────

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const _groceryTabs = [_HomeTab(), CategoriesScreen(), CartScreen(), ProfileScreen()];
  static const _foodTabs = [FoodHomeScreen(), FoodSearchScreen(), CartScreen(), ProfileScreen()];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.vr;
    final tab = ref.watch(homeTabProvider);
    final cartCount = ref.watch(cartCountProvider);
    final food = ref.watch(appModeProvider) == AppMode.food;
    final accent = food ? Food.flame : c.accent;
    return AreaGate(
      child: PopScope(
        canPop: tab == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) ref.read(homeTabProvider.notifier).state = 0;
        },
        child: Scaffold(
          body: _OpenTappedOrder(
            child: IndexedStack(
              key: ValueKey(food),
              index: tab,
              children: food ? _foodTabs : _groceryTabs,
            ),
          ),
          bottomNavigationBar: _LiquidGlassTabBar(
            index: tab,
            food: food,
            accent: accent,
            cartCount: cartCount,
            onSelect: (i) {
              ref.read(homeTabProvider.notifier).state = i;
              refreshCatalog(ref);
            },
          ),
        ),
      ),
    );
  }
}

// ── Home feed ────────────────────────────────────────────────────────────────

class _HomeTab extends ConsumerWidget {
  const _HomeTab();

  void _openQuery(BuildContext context, ProductQuery q) => context.push('/search', extra: q);

  void _openBanner(BuildContext context, BannerModel b) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => CollectionScreen.banner(b)));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.vr;
    final homeAsync = ref.watch(homeProvider);
    final signedIn = ref.watch(authProvider).valueOrNull != null;

    return Scaffold(
      backgroundColor: c.page,
      body: SafeArea(
        bottom: false,
        child: homeAsync.view(
          loading: () => Column(children: [
            AmbientMeshBackdrop(
              style: AmbientMeshStyle.groceryGlow,
              child: Column(children: [_TopBar(signedIn: signedIn), const _SwitchRow()]),
            ),
            const Expanded(child: _HomeSkeleton()),
          ]),
          error: (e, _) => Column(children: [
            AmbientMeshBackdrop(
              style: AmbientMeshStyle.groceryGlow,
              child: Column(children: [_TopBar(signedIn: signedIn), const _SwitchRow()]),
            ),
            Expanded(
              child: EmptyState(
                icon: isOffline(e) ? Icons.wifi_off_rounded : Icons.storefront_outlined,
                title: "Couldn't load the store",
                message: apiMessage(e),
                actionLabel: 'Retry',
                onAction: () => ref.invalidate(homeProvider),
                isError: true,
              ),
            ),
          ]),
          data: (home) => RefreshIndicator(
            color: c.actionAccent,
            onRefresh: () => ref.read(homeProvider.notifier).refresh(),
            child: CustomScrollView(slivers: [
              SliverToBoxAdapter(
                child: AmbientMeshBackdrop(
                  style: AmbientMeshStyle.groceryGlow,
                  child: Column(children: [_TopBar(signedIn: signedIn), const _SwitchRow()]),
                ),
              ),
              SliverPersistentHeader(pinned: true, delegate: _SearchHeader()),
              if (signedIn) const SliverToBoxAdapter(child: _DeliverTo()),
              SliverToBoxAdapter(child: _AreaNotice(signedIn: signedIn)),
              if (home.sections.isNotEmpty) ...[
                for (final s in home.sections)
                  SliverToBoxAdapter(
                    child: HomeSectionView(
                      section: s,
                      onProduct: (p) => context.push('/product/${p.id}'),
                      onBanner: (b) => _openBanner(context, b),
                      onCategory: (cat) => _openQuery(context, ProductQuery(categoryId: cat.id, title: cat.name)),
                      onSeeAll: s.kind == 'CATEGORIES'
                          ? () => ref.read(homeTabProvider.notifier).state = 1
                          : () => Navigator.push(context, MaterialPageRoute(builder: (_) => CollectionScreen.section(s))),
                    ),
                  ),
              ] else ...[
                if (home.banners.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: HomeBannerSlider(
                        banners: home.banners,
                        onTap: (b) => _openBanner(context, b),
                      ),
                    ),
                  ),
                if (home.categories.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: SectionHeader(
                      title: 'Shop by category',
                      onSeeAll: () => ref.read(homeTabProvider.notifier).state = 1,
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: CategoryChipRow(
                      categories: home.categories,
                      onTap: (cat) => _openQuery(context, ProductQuery(categoryId: cat.id, title: cat.name)),
                    ),
                  ),
                ],
                ..._rail(context, 'Recently viewed', home.recentlyViewed, null),
                ..._rail(
                  context,
                  'Trending now',
                  home.trending.isNotEmpty ? home.trending : home.dealsOfTheDay,
                  const ProductQuery(title: 'Trending now', sort: SortOption.discount),
                ),
                ..._rail(context, 'Featured', home.featured, null),
                ..._rail(
                  context,
                  'New arrivals',
                  home.newArrivals,
                  const ProductQuery(title: 'New arrivals', sort: SortOption.newest),
                ),
                if (home.topSelling.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: SectionHeader(
                      title: 'Top selling',
                      onSeeAll: () => _openQuery(context, const ProductQuery(title: 'Top selling', sort: SortOption.popularity)),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    sliver: SliverLayoutBuilder(builder: (_, constraints) {
                      final cols = vrGridColumns(constraints.crossAxisExtent);
                      return SliverGrid(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          mainAxisExtent: kProductCardHeight,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (_, i) => ProductGridCard(
                            product: home.topSelling[i],
                            onTap: () => context.push('/product/${home.topSelling[i].id}'),
                          ),
                          childCount: home.topSelling.length,
                        ),
                      );
                    }),
                  ),
                ],
                ..._rail(context, 'Most ordered', home.mostOrdered, null),
                ..._rail(context, 'Recommended for you', home.recommended, null),
              ],
              const SliverToBoxAdapter(child: _ValleySuiteStrip()),
              const SliverToBoxAdapter(child: _Promises()),
              const SliverToBoxAdapter(child: SizedBox(height: 28)),
            ]),
          ),
        ),
      ),
    );
  }

  List<Widget> _rail(BuildContext context, String title, List<ProductModel> products, ProductQuery? seeAll) {
    if (products.isEmpty) return const [];
    return [
      SliverToBoxAdapter(
        child: SectionHeader(title: title, onSeeAll: seeAll == null ? null : () => _openQuery(context, seeAll)),
      ),
      SliverToBoxAdapter(
        child: SizedBox(
          height: kProductCardHeight,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: products.length,
            itemBuilder: (_, i) => ProductCard(
              product: products[i],
              onTap: () => context.push('/product/${products[i].id}'),
            ),
          ),
        ),
      ),
    ];
  }
}

class _TopBar extends ConsumerWidget {
  final bool signedIn;
  const _TopBar({required this.signedIn});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = signedIn ? (ref.watch(unreadCountProvider).valueOrNull ?? 0) : 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 14, 4),
      child: Row(children: [
        const VrLogo(height: 30),
        const Spacer(),
        LiquidGlassSurface(
          capsule: true,
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            _TopAction(
              tooltip: 'Valley AI Assistant',
              icon: Icons.auto_awesome_outlined,
              accent: true,
              onPressed: () => context.push('/valley-ai'),
            ),
            const SizedBox(width: 2),
            _TopAction(
              tooltip: 'Wishlist',
              icon: Icons.favorite_border_rounded,
              onPressed: () => signedIn
                  ? Navigator.push(context, MaterialPageRoute(builder: (_) => const WishlistScreen()))
                  : context.push('/login'),
            ),
            const SizedBox(width: 2),
            _TopAction(
              tooltip: 'Notifications',
              icon: Icons.notifications_none_rounded,
              badge: unread,
              onPressed: () => signedIn
                  ? Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()))
                  : context.push('/login'),
              badgeTextColor: Colors.white,
            ),
          ]),
        ),
      ]),
    );
  }
}

class _TopAction extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final int badge;
  final bool accent;
  final Color? badgeTextColor;
  const _TopAction({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.badge = 0,
    this.accent = false,
    this.badgeTextColor,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return IconButton(
      tooltip: tooltip,
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      padding: EdgeInsets.zero,
      style: IconButton.styleFrom(
        backgroundColor: accent ? c.accentTile : Colors.transparent,
        shape: const CircleBorder(),
      ),
      icon: Badge(
        isLabelVisible: badge > 0,
        backgroundColor: c.deal,
        textColor: badgeTextColor ?? Colors.white,
        label: Text(badge > 9 ? '9+' : '$badge'),
        child: Icon(icon, size: 19, color: accent ? c.actionAccent : c.ink),
      ),
      onPressed: onPressed,
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow();
  @override
  Widget build(BuildContext context) => const Padding(padding: EdgeInsets.fromLTRB(16, 4, 16, 10), child: ModeSwitch());
}

class _SearchHeader extends SliverPersistentHeaderDelegate {
  @override
  double get minExtent => 64;
  @override
  double get maxExtent => 64;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final c = context.vr;
    return Container(
      height: maxExtent,
      color: c.page.withValues(alpha: overlapsContent ? 0.96 : 1),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
      child: Material(
        color: c.card,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => context.push('/search'),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: c.line, width: 0.85),
              boxShadow: c.isDark
                  ? null
                  : [BoxShadow(color: Brand.obsidian.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 3))],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(children: [
              Icon(Icons.search_rounded, color: c.actionAccent, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text('Search products, brands and more', style: TextStyle(color: c.muted, fontSize: 14))),
              Container(width: 1, height: 18, color: c.line),
              const SizedBox(width: 10),
              Icon(Icons.tune_rounded, color: c.muted, size: 18),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) => false;
}

class _DeliverTo extends ConsumerWidget {
  const _DeliverTo();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.vr;
    final addresses = ref.watch(addressProvider).valueOrNull ?? const [];
    final def = addresses.isEmpty ? null : addresses.firstWhere((a) => a.isDefault, orElse: () => addresses.first);
    final label = def == null
        ? 'Add a delivery address'
        : '${def.type[0]}${def.type.substring(1).toLowerCase()} · ${[def.addressLine2, def.city].whereType<String>().where((s) => s.isNotEmpty).join(', ')}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
      child: AppCard(
        radius: 14,
        color: c.surface,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddressListScreen())),
        child: Row(children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: c.accentTile,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.location_on_rounded, size: 14, color: c.actionAccent),
          ),
          const SizedBox(width: 8),
          Text('Deliver to ', style: TextStyle(fontSize: 12, color: c.muted)),
          Expanded(
            child: Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, color: c.ink, fontWeight: FontWeight.w600)),
          ),
          Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: c.muted),
        ]),
      ),
    );
  }
}

class _AreaNotice extends ConsumerWidget {
  final bool signedIn;
  const _AreaNotice({required this.signedIn});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(appConfigProvider);
    final area = ServiceArea.current;
    if (area == null || !area.enabled) return const SizedBox.shrink();
    final List<AddressModel> addresses =
        signedIn ? (ref.watch(addressProvider).valueOrNull ?? const <AddressModel>[]) : const <AddressModel>[];
    final def = addresses.isEmpty ? null : addresses.firstWhere((a) => a.isDefault, orElse: () => addresses.first);
    final problem = def?.latitude == null || def?.longitude == null
        ? null
        : area.problem(def!.latitude!, def.longitude!, pincode: def.pincode);

    if (problem == null) return const SizedBox.shrink();
    final c = context.vr;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: c.dangerBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Brand.danger.withValues(alpha: 0.28)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.location_off_outlined, color: Brand.danger, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text("We don't deliver to your address yet",
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: c.isDark ? const Color(0xFFFCA5A5) : const Color(0xFF7F1D1D))),
              const SizedBox(height: 3),
              Text(
                'Valley Rush currently delivers ${area.description}. You can browse, but orders to this address can\'t be placed.',
                style: TextStyle(fontSize: 12.5, color: c.isDark ? c.inkSoft : const Color(0xFF7F1D1D), height: 1.35),
              ),
              const SizedBox(height: 6),
              GestureDetector(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddressListScreen())),
                child: const Text('Choose another address',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Brand.danger)),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Quick discovery strip for upcoming Valley Rush ecosystem experiences.
class _ValleySuiteStrip extends StatelessWidget {
  const _ValleySuiteStrip();

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    const entries = [
      (Icons.stars_rounded, 'Rush Rewards', '/rush-rewards'),
      (Icons.workspace_premium_rounded, 'Rush Club', '/rush-club'),
      (Icons.bolt_rounded, 'Daily Rush', '/daily-rush'),
      (Icons.auto_awesome_rounded, 'Valley AI', '/valley-ai'),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SectionHeader(title: 'More from Valley Rush', subtitle: 'New member experiences launching soon'),
      SizedBox(
        height: 82,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          itemCount: entries.length,
          separatorBuilder: (_, _) => const SizedBox(width: 10),
          itemBuilder: (_, i) {
            final (icon, label, route) = entries[i];
            return InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => context.push(route),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: c.line),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: c.accentTile, borderRadius: BorderRadius.circular(12)),
                    child: Icon(icon, color: c.accentDeep, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.ink)),
                    Text('Preview', style: TextStyle(fontSize: 11, color: c.accentDeep, fontWeight: FontWeight.w600)),
                  ]),
                ]),
              ),
            );
          },
        ),
      ),
    ]);
  }
}

/// Brand promises strip — iOS `promisesStrip` with bolt emblem & stone icon wells.
class _Promises extends StatelessWidget {
  const _Promises();

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    const items = [
      (Icons.local_shipping_outlined, 'Fast Delivery', 'At your doorstep'),
      (Icons.verified_user_outlined, 'Secure Payment', 'Shop with confidence'),
      (Icons.local_offer_outlined, 'Great Deals', 'Everyday savings'),
      (Icons.headset_mic_outlined, '24/7 Support', "We're here for you"),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 22, 14, 0),
      child: AppCard(
        radius: 22,
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                gradient: c.isDark ? Brand.buttonDark : Brand.button,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.bolt_rounded, size: 14, color: Colors.white),
            ),
            const SizedBox(width: 8),
            Text(
              'Fast local delivery, always',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: c.ink),
            ),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            for (final (icon, title, sub) in items)
              Expanded(
                child: Column(children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: c.accentTile,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: c.line.withValues(alpha: 0.7), width: 0.75),
                    ),
                    child: Icon(icon, color: c.actionAccent, size: 18),
                  ),
                  const SizedBox(height: 6),
                  Text(title,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: c.ink)),
                  Text(sub,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 9, color: c.muted)),
                ]),
              ),
          ]),
        ]),
      ),
    );
  }
}

/// Floating Liquid Glass capsule navigation bar matching `ValleyRush_Ios` `LiquidGlassTabBar`.
class _LiquidGlassTabBar extends StatelessWidget {
  final int index;
  final bool food;
  final Color accent;
  final int cartCount;
  final ValueChanged<int> onSelect;

  const _LiquidGlassTabBar({
    required this.index,
    required this.food,
    required this.accent,
    required this.cartCount,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final items = [
      (food ? Icons.restaurant_outlined : Icons.home_outlined, food ? Icons.restaurant_rounded : Icons.home_rounded, food ? 'Food' : 'Home', 0),
      (food ? Icons.search_rounded : Icons.grid_view_outlined, food ? Icons.search_rounded : Icons.grid_view_rounded, food ? 'Search' : 'Categories', 0),
      (Icons.shopping_bag_outlined, Icons.shopping_bag_rounded, 'Cart', cartCount),
      (Icons.person_outline_rounded, Icons.person_rounded, 'Profile', 0),
    ];

    return ColoredBox(
      color: Colors.transparent,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 4, 16, bottomInset > 0 ? bottomInset + 6 : 12),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: LiquidGlassSurface(
              capsule: true,
              padding: const EdgeInsets.all(5),
              child: SizedBox(
                height: 52,
                child: LayoutBuilder(builder: (context, constraints) {
                  final slotWidth = constraints.maxWidth / items.length;
                  return Stack(children: [
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      left: slotWidth * index,
                      top: 0,
                      bottom: 0,
                      width: slotWidth,
                      child: Container(
                        decoration: BoxDecoration(
                          color: c.isDark
                              ? (food ? Food.flame.withValues(alpha: 0.22) : Colors.white.withValues(alpha: 0.12))
                              : (food ? Food.flame.withValues(alpha: 0.12) : Brand.obsidianAction.withValues(alpha: 0.08)),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: c.isDark
                                ? Colors.white.withValues(alpha: 0.16)
                                : (food ? Food.flame.withValues(alpha: 0.22) : Brand.obsidianAction.withValues(alpha: 0.10)),
                            width: 0.85,
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (var i = 0; i < items.length; i++)
                          Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => onSelect(i),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Badge(
                                    isLabelVisible: items[i].$4 > 0,
                                    backgroundColor: accent,
                                    textColor: Colors.white,
                                    label: Text(items[i].$4 > 9 ? '9+' : '${items[i].$4}'),
                                    child: Icon(
                                      i == index ? items[i].$2 : items[i].$1,
                                      size: 20,
                                      color: i == index
                                          ? (food ? accent : (c.isDark ? c.actionAccent : Brand.obsidianAction))
                                          : c.muted,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    items[i].$3,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: i == index ? FontWeight.w700 : FontWeight.w500,
                                      color: i == index
                                          ? (food ? accent : (c.isDark ? c.actionAccent : Brand.obsidianAction))
                                          : c.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ]);
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return VrShimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          const VrSkeletonBox(height: 48, radius: 14),
          const SizedBox(height: 16),
          const VrSkeletonBox(height: 176, radius: 22),
          const SizedBox(height: 22),
          Row(
            children: List.generate(
              5,
              (_) => const Padding(padding: EdgeInsets.only(right: 12), child: VrSkeletonBox(width: 58, height: 58, radius: 18)),
            ),
          ),
          const SizedBox(height: 22),
          const Row(children: [
            Expanded(child: VrSkeletonBox(height: 248, radius: 16)),
            SizedBox(width: 12),
            Expanded(child: VrSkeletonBox(height: 248, radius: 16)),
          ]),
        ],
      ),
    );
  }
}

/// Opens the order whose push alert was tapped in the phone's notification bar.
class _OpenTappedOrder extends ConsumerStatefulWidget {
  final Widget child;
  const _OpenTappedOrder({required this.child});
  @override
  ConsumerState<_OpenTappedOrder> createState() => _OpenTappedOrderState();
}

class _OpenTappedOrderState extends ConsumerState<_OpenTappedOrder> {
  @override
  void initState() {
    super.initState();
    NotificationService.pendingOrder.addListener(_open);
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  @override
  void dispose() {
    NotificationService.pendingOrder.removeListener(_open);
    super.dispose();
  }

  void _open() {
    final id = NotificationService.pendingOrder.value;
    if (id == null || !mounted || ref.read(authProvider).valueOrNull == null) return;
    NotificationService.pendingOrder.value = null;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: id)));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
