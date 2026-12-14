import '../../../core/network/api_error.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/app_config/app_config.dart';
import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../address/area_gate.dart';
import '../../address/models/address_model.dart';
import '../../address/providers/address_provider.dart';
import '../../address/screens/address_list_screen.dart';
import '../../auth/models/home_model.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/providers/home_provider.dart';
import '../../cart/providers/cart_provider.dart';
import '../../cart/screens/cart_screen.dart';
import '../../notifications/screens/notifications_screen.dart';
import '../../orders/screens/order_detail_screen.dart';
import '../../notifications/services/notification_service.dart';
import '../../profile/screens/profile_screen.dart';
import '../../food/providers/food_providers.dart';
import '../../food/screens/food_home_screen.dart';
import '../../food/screens/food_search_screen.dart';
import '../../food/widgets/food_widgets.dart';
import '../../food/widgets/mode_switch.dart';
import '../../search/models/product_query.dart';
import '../../wishlist/screens/wishlist_screen.dart';
import '../widgets/banner_slider.dart';
import '../widgets/category_grid.dart';
import '../widgets/product_card.dart';
import '../widgets/home_sections.dart';
import 'collection_screen.dart';
import 'categories_screen.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/catalog_refresh.dart';

/// Which bottom tab is showing (other screens can switch it, e.g. "See All").
final homeTabProvider = StateProvider<int>((ref) => 0);

/// Back to the Home tab from anywhere ("Shop now", "Continue shopping"). The cart
/// and profile are tabs inside /home, so a plain go('/home') would stay put.
void goShopping(BuildContext context, WidgetRef ref) {
  ref.read(homeTabProvider.notifier).state = 0;
  context.go('/home');
}

// ── Root shell ───────────────────────────────────────────────────────────────
// Grocery: Home · Categories · Cart · Profile.   Food: Food · Search · Cart · Profile.
// The Grocery | Food switch sits at the top of each side's home.

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const _groceryTabs = [
    _HomeTab(),
    CategoriesScreen(),
    CartScreen(),
    ProfileScreen(),
  ];
  static const _foodTabs = [
    FoodHomeScreen(),
    FoodSearchScreen(),
    CartScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(homeTabProvider);
    final cartCount = ref.watch(cartCountProvider);
    final food = ref.watch(appModeProvider) == AppMode.food;
    final accent = food ? Food.flame : Brand.violet;
    // Outside the delivery area the whole app is one "not here yet" screen.
    return AreaGate(
      child: PopScope(
        // Back on another tab returns Home instead of leaving the app.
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
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Brand.line)),
            ),
            child: NavigationBar(
              selectedIndex: tab,
              indicatorColor: food ? Food.peach : null,
              onDestinationSelected: (i) {
                ref.read(homeTabProvider.notifier).state = i;
                refreshCatalog(
                  ref,
                ); // the tabs stay alive: bring their prices up to date
              },
              destinations: [
                if (food) ...const [
                  NavigationDestination(
                    icon: Icon(Icons.restaurant_outlined),
                    selectedIcon: Icon(
                      Icons.restaurant_rounded,
                      color: Food.ember,
                    ),
                    label: 'Food',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.search_rounded),
                    selectedIcon: Icon(
                      Icons.manage_search_rounded,
                      color: Food.ember,
                    ),
                    label: 'Search',
                  ),
                ] else ...const [
                  NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home_rounded),
                    label: 'Home',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.grid_view_outlined),
                    selectedIcon: Icon(Icons.grid_view_rounded),
                    label: 'Categories',
                  ),
                ],
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: cartCount > 0,
                    backgroundColor: accent,
                    label: Text(cartCount > 9 ? '9+' : '$cartCount'),
                    child: const Icon(Icons.shopping_cart_outlined),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: cartCount > 0,
                    backgroundColor: accent,
                    label: Text(cartCount > 9 ? '9+' : '$cartCount'),
                    child: const Icon(Icons.shopping_cart_rounded),
                  ),
                  label: 'Cart',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(Icons.person_rounded),
                  label: 'Profile',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Home feed ─────────────────────────────────────────────────────────────────

class _HomeTab extends ConsumerWidget {
  const _HomeTab();

  void _openQuery(BuildContext context, ProductQuery q) =>
      context.push('/search', extra: q);

  /// A banner opens the products the admin chose for it, in its page layout.
  void _openBanner(BuildContext context, BannerModel b) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => CollectionScreen.banner(b)),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final homeAsync = ref.watch(homeProvider);
    final signedIn = ref.watch(authProvider).valueOrNull != null;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: homeAsync.view(
          loading: () => Column(
            children: [
              _TopBar(signedIn: signedIn),
              const _SwitchRow(),
              const Expanded(child: _HomeSkeleton()),
            ],
          ),
          error: (e, _) => Column(
            children: [
              _TopBar(signedIn: signedIn),
              const _SwitchRow(),
              Expanded(
                child: EmptyState(
                  icon: isOffline(e)
                      ? Icons.wifi_off_rounded
                      : Icons.storefront_outlined,
                  title: "Couldn't load the store",
                  message: apiMessage(e),
                  actionLabel: 'Retry',
                  onAction: () => ref.invalidate(homeProvider),
                ),
              ),
            ],
          ),
          data: (home) => RefreshIndicator(
            color: Brand.violet,
            onRefresh: () => ref.read(homeProvider.notifier).refresh(),
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: _TopBar(signedIn: signedIn)),
                const SliverToBoxAdapter(child: _SwitchRow()),
                SliverPersistentHeader(pinned: true, delegate: _SearchHeader()),
                if (home.categories.isNotEmpty)
                  SliverToBoxAdapter(
                    child: _FloatingCategoryChips(
                      categories: home.categories,
                      onTap: (cat) => _openQuery(
                        context,
                        ProductQuery(categoryId: cat.id, title: cat.name),
                      ),
                    ),
                  ),
                if ((home.trending.isNotEmpty
                        ? home.trending
                        : home.dealsOfTheDay)
                    .isNotEmpty)
                  SliverToBoxAdapter(
                    child: _FloatingItemsBanner(
                      products:
                          (home.trending.isNotEmpty
                                  ? home.trending
                                  : home.dealsOfTheDay)
                              .take(4)
                              .toList(),
                      onTap: (product) =>
                          context.push('/product/${product.id}'),
                    ),
                  ),
                if (signedIn) const SliverToBoxAdapter(child: _DeliverTo()),
                SliverToBoxAdapter(child: _AreaNotice(signedIn: signedIn)),

                // The home screen as the admin arranged it (order, layouts, sizes).
                if (home.sections.isNotEmpty) ...[
                  for (final s in home.sections)
                    SliverToBoxAdapter(
                      child: HomeSectionView(
                        section: s,
                        onProduct: (p) => context.push('/product/${p.id}'),
                        onBanner: (b) => _openBanner(context, b),
                        onCategory: (cat) => _openQuery(
                          context,
                          ProductQuery(categoryId: cat.id, title: cat.name),
                        ),
                        onSeeAll: s.kind == 'CATEGORIES'
                            ? () => ref.read(homeTabProvider.notifier).state = 1
                            : () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => CollectionScreen.section(s),
                                ),
                              ),
                      ),
                    ),
                  const SliverToBoxAdapter(child: _Promises()),
                  const SliverToBoxAdapter(child: SizedBox(height: 28)),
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
                        onSeeAll: () =>
                            ref.read(homeTabProvider.notifier).state = 1,
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: CategoryChipRow(
                        categories: home.categories,
                        onTap: (cat) => _openQuery(
                          context,
                          ProductQuery(categoryId: cat.id, title: cat.name),
                        ),
                      ),
                    ),
                  ],

                  ..._rail(
                    context,
                    'Recently viewed',
                    home.recentlyViewed,
                    null,
                  ),
                  ..._rail(
                    context,
                    'Trending now',
                    home.trending.isNotEmpty
                        ? home.trending
                        : home.dealsOfTheDay,
                    const ProductQuery(
                      title: 'Trending now',
                      sort: SortOption.discount,
                    ),
                  ),
                  ..._rail(context, 'Featured', home.featured, null),
                  ..._rail(
                    context,
                    'New arrivals',
                    home.newArrivals,
                    const ProductQuery(
                      title: 'New arrivals',
                      sort: SortOption.newest,
                    ),
                  ),

                  if (home.topSelling.isNotEmpty) ...[
                    SliverToBoxAdapter(
                      child: SectionHeader(
                        title: 'Top selling',
                        onSeeAll: () => _openQuery(
                          context,
                          const ProductQuery(
                            title: 'Top selling',
                            sort: SortOption.popularity,
                          ),
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              mainAxisExtent: kProductCardHeight,
                            ),
                        delegate: SliverChildBuilderDelegate(
                          (_, i) => ProductGridCard(
                            product: home.topSelling[i],
                            onTap: () => context.push(
                              '/product/${home.topSelling[i].id}',
                            ),
                          ),
                          childCount: home.topSelling.length,
                        ),
                      ),
                    ),
                  ],

                  ..._rail(context, 'Most ordered', home.mostOrdered, null),
                  ..._rail(
                    context,
                    'Recommended for you',
                    home.recommended,
                    null,
                  ),

                  const SliverToBoxAdapter(child: _Promises()),
                  const SliverToBoxAdapter(child: SizedBox(height: 28)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _rail(
    BuildContext context,
    String title,
    List<ProductModel> products,
    ProductQuery? seeAll,
  ) {
    if (products.isEmpty) return const [];
    return [
      SliverToBoxAdapter(
        child: SectionHeader(
          title: title,
          onSeeAll: seeAll == null ? null : () => _openQuery(context, seeAll),
        ),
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
    final unread = signedIn
        ? (ref.watch(unreadCountProvider).valueOrNull ?? 0)
        : 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 6, 4),
      child: Row(
        children: [
          const VrLogo(height: 30),
          const Spacer(),
          IconButton(
            tooltip: 'Wishlist',
            icon: const Icon(Icons.favorite_border_rounded, color: Brand.ink),
            onPressed: () => signedIn
                ? Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const WishlistScreen()),
                  )
                : context.push('/login'),
          ),
          IconButton(
            tooltip: 'Notifications',
            icon: Badge(
              isLabelVisible: unread > 0,
              backgroundColor: Brand.violet,
              label: Text(unread > 9 ? '9+' : '$unread'),
              child: const Icon(
                Icons.notifications_none_rounded,
                color: Brand.ink,
              ),
            ),
            onPressed: () => signedIn
                ? Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const NotificationsScreen(),
                    ),
                  )
                : context.push('/login'),
          ),
        ],
      ),
    );
  }
}

/// The Grocery | Food switch on the grocery home.
class _SwitchRow extends StatelessWidget {
  const _SwitchRow();
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.fromLTRB(16, 2, 16, 8),
    child: ModeSwitch(),
  );
}

class _SearchHeader extends SliverPersistentHeaderDelegate {
  @override
  double get minExtent => 62;
  @override
  double get maxExtent => 62;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    // Exactly the header's extent: a shorter child breaks the sliver layout.
    return Container(
      height: maxExtent,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
      child: Material(
        color: Brand.page,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => context.push('/search'),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Brand.line),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: const Row(
              children: [
                Icon(Icons.search_rounded, color: Brand.muted, size: 21),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Search products, brands and more',
                    style: TextStyle(color: Brand.faint, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) =>
      false;
}

class _FloatingCategoryChips extends StatelessWidget {
  final List<CategoryModel> categories;
  final ValueChanged<CategoryModel> onTap;
  const _FloatingCategoryChips({required this.categories, required this.onTap});

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 48,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
      itemCount: categories.length + 3,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (context, index) {
        const quickCategories = ['Food', 'Rice', 'Dal'];
        final isQuickCategory = index < quickCategories.length;
        final category = isQuickCategory
            ? null
            : categories[index - quickCategories.length];
        final label = category?.name ?? quickCategories[index];
        return ActionChip(
          onPressed: () => category == null
              ? context.push(
                  '/search',
                  extra: ProductQuery(q: label, title: label),
                )
              : onTap(category),
          avatar: Icon(categoryIcon(label), size: 17, color: Brand.violet),
          label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          backgroundColor: Colors.white,
          side: const BorderSide(color: Brand.lavenderLine),
          shape: const StadiumBorder(),
          labelStyle: const TextStyle(
            fontSize: 12,
            color: Brand.ink,
            fontWeight: FontWeight.w600,
          ),
          visualDensity: VisualDensity.compact,
        );
      },
    ),
  );
}

class _FloatingItemsBanner extends StatelessWidget {
  final List<ProductModel> products;
  final ValueChanged<ProductModel> onTap;
  const _FloatingItemsBanner({required this.products, required this.onTap});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      gradient: Brand.hero,
      borderRadius: BorderRadius.circular(20),
      boxShadow: [
        BoxShadow(
          color: Brand.violet.withValues(alpha: .15),
          blurRadius: 16,
          offset: const Offset(0, 7),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 17),
            SizedBox(width: 7),
            Text(
              'Popular picks',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: products.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            mainAxisExtent: 58,
          ),
          itemBuilder: (context, index) {
            final product = products[index];
            return Material(
              color: Colors.white.withValues(alpha: .96),
              borderRadius: BorderRadius.circular(13),
              child: InkWell(
                borderRadius: BorderRadius.circular(13),
                onTap: () => onTap(product),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.shopping_bag_outlined,
                        size: 19,
                        color: Brand.violet,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              product.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Brand.ink,
                              ),
                            ),
                            Text(
                              '₹${product.sellingPrice.round()}',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: Brand.violetDeep,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    ),
  );
}

class _DeliverTo extends ConsumerWidget {
  const _DeliverTo();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addresses = ref.watch(addressProvider).valueOrNull ?? const [];
    final def = addresses.isEmpty
        ? null
        : addresses.firstWhere(
            (a) => a.isDefault,
            orElse: () => addresses.first,
          );
    final label = def == null
        ? 'Add a delivery address'
        : '${def.type[0]}${def.type.substring(1).toLowerCase()} · ${[def.addressLine2, def.city].whereType<String>().where((s) => s.isNotEmpty).join(', ')}';
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const AddressListScreen()),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
        child: Row(
          children: [
            const Icon(
              Icons.location_on_rounded,
              size: 17,
              color: Brand.violet,
            ),
            const SizedBox(width: 6),
            const Text(
              'Deliver to ',
              style: TextStyle(fontSize: 12.5, color: Brand.muted),
            ),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Brand.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: Brand.ink,
            ),
          ],
        ),
      ),
    );
  }
}

/// Where we deliver, and a clear warning when the customer's address is outside it,
/// before they spend time choosing products.
class _AreaNotice extends ConsumerWidget {
  final bool signedIn;
  const _AreaNotice({required this.signedIn});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(appConfigProvider); // rebuild once the area has loaded
    final area = ServiceArea.current;
    if (area == null || !area.enabled) return const SizedBox.shrink();
    // Typed list: an untyped `const []` here made firstWhere throw for every signed-in
    // customer with an address, which blanked the whole home screen.
    final List<AddressModel> addresses = signedIn
        ? (ref.watch(addressProvider).valueOrNull ?? const <AddressModel>[])
        : const <AddressModel>[];
    final def = addresses.isEmpty
        ? null
        : addresses.firstWhere(
            (a) => a.isDefault,
            orElse: () => addresses.first,
          );
    final problem = def?.latitude == null || def?.longitude == null
        ? null
        : area.problem(def!.latitude!, def.longitude!, pincode: def.pincode);

    // Inside the area: nothing to say. Only a problem is worth the space.
    if (problem == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFDECEC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFFECACA)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.location_off_outlined,
              color: Color(0xFFDC2626),
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "We don't deliver to your address yet",
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      color: Color(0xFF7F1D1D),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Valley Rush currently delivers ${area.description}. You can browse, but orders to this address can\'t be placed.',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF7F1D1D),
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AddressListScreen(),
                      ),
                    ),
                    child: const Text(
                      'Choose another address',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFDC2626),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Brand promises strip — Fast Delivery · Secure Payment · Great Deals · 24/7 Support.
class _Promises extends StatelessWidget {
  const _Promises();

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.local_shipping_outlined, 'Fast Delivery', 'At your doorstep'),
      (Icons.verified_user_outlined, 'Secure Payment', 'Shop with confidence'),
      (Icons.local_offer_outlined, 'Great Deals', 'Everyday savings'),
      (Icons.headset_mic_outlined, '24/7 Support', "We're here for you"),
    ];
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 24, 14, 0),
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: Brand.lavender,
        borderRadius: BorderRadius.circular(Brand.radiusLg),
      ),
      child: Row(
        children: [
          for (final (icon, title, sub) in items)
            Expanded(
              child: Column(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(icon, color: Brand.violet, size: 21),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: Brand.ink,
                    ),
                  ),
                  Text(
                    sub,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 9, color: Brand.muted),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ── Loading skeleton ──────────────────────────────────────────────────────────

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget box(double w, double h, {double r = 14}) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(r),
      ),
    );
    return Shimmer.fromColors(
      baseColor: Brand.lavender,
      highlightColor: Colors.white,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              box(150, 30),
              const Spacer(),
              box(30, 30, r: 15),
              const SizedBox(width: 12),
              box(30, 30, r: 15),
            ],
          ),
          const SizedBox(height: 16),
          box(double.infinity, 48),
          const SizedBox(height: 16),
          box(double.infinity, 172, r: 20),
          const SizedBox(height: 22),
          Row(
            children: List.generate(
              5,
              (_) => Padding(
                padding: const EdgeInsets.only(right: 12),
                child: box(56, 56, r: 18),
              ),
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: List.generate(
              2,
              (_) => Padding(
                padding: const EdgeInsets.only(right: 12),
                child: box(156, 240),
              ),
            ),
          ),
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
    if (id == null || !mounted || ref.read(authProvider).valueOrNull == null)
      return;
    NotificationService.pendingOrder.value = null;
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: id)));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
