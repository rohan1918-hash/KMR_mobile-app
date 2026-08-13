import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/constants/app_colors.dart';
import '../../auth/models/home_model.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/providers/home_provider.dart';
import '../../cart/providers/cart_provider.dart';
import '../../cart/screens/cart_screen.dart';
import '../widgets/banner_slider.dart';
import '../widgets/category_grid.dart';
import '../widgets/product_card.dart';
import '../../search/models/product_query.dart';
import '../../wishlist/screens/wishlist_screen.dart';
import '../../orders/screens/orders_screen.dart';
import '../../address/screens/address_list_screen.dart';
import '../../profile/screens/profile_edit_screen.dart';
import '../../legal/screens/legal_hub_screen.dart';
import '../../legal/screens/contact_us_screen.dart';
import 'categories_screen.dart';

// ── Root shell ────────────────────────────────────────────────────────────────

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _tab = 0;

  static const _tabs = [
    _HomeTab(),
    CategoriesScreen(),
    WishlistScreen(),
    CartScreen(),
    _AccountTab(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: IndexedStack(index: _tab, children: _tabs),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textGrey,
        selectedFontSize: 11,
        unselectedFontSize: 11,
        currentIndex: _tab,
        elevation: 8,
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'Home'),
          BottomNavigationBarItem(
              icon: Icon(Icons.category_outlined),
              activeIcon: Icon(Icons.category),
              label: 'Categories'),
          BottomNavigationBarItem(
              icon: Icon(Icons.favorite_outline),
              activeIcon: Icon(Icons.favorite),
              label: 'Wishlist'),
          BottomNavigationBarItem(
              icon: Icon(Icons.shopping_cart_outlined),
              activeIcon: Icon(Icons.shopping_cart),
              label: 'Cart'),
          BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Account'),
        ],
        onTap: (i) => setState(() => _tab = i),
      ),
    );
  }
}

// ── Home feed tab ─────────────────────────────────────────────────────────────

class _HomeTab extends ConsumerWidget {
  const _HomeTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final homeAsync = ref.watch(homeProvider);

    return homeAsync.when(
      loading: () => const _HomeSkeleton(),
      error: (e, _) => _ErrorView(
          message: e.toString(),
          onRetry: () => ref.invalidate(homeProvider)),
      data: (home) => RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => ref.read(homeProvider.notifier).refresh(),
        child: CustomScrollView(
          slivers: [
            // ── App Bar ─────────────────────────────────────────
            SliverAppBar(
              pinned: true,
              backgroundColor: AppColors.dark,
              elevation: 0,
              title: GestureDetector(
                onTap: () => context.push('/search'),
                child: Container(
                  height: 38,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Row(
                    children: [
                      SizedBox(width: 10),
                      Icon(Icons.search, color: AppColors.textGrey, size: 18),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Search Valley Rush',
                          style: TextStyle(
                              color: AppColors.textGrey, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                Consumer(builder: (context, ref, _) {
                  final count = ref.watch(cartCountProvider);
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      IconButton(
                        tooltip: 'Cart',
                        icon: const Icon(Icons.shopping_cart_outlined,
                            color: Colors.white),
                        onPressed: () => context.push('/cart'),
                      ),
                      if (count > 0)
                        Positioned(
                          top: 6, right: 6,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                            constraints: const BoxConstraints(
                                minWidth: 16, minHeight: 16),
                            child: Text(
                              count > 9 ? '9+' : '$count',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: Colors.black,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                    ],
                  );
                }),
              ],
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(30),
                child: Container(
                  color: AppColors.dark.withValues(alpha: 0.9),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                  alignment: Alignment.centerLeft,
                  child: Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          color: Colors.white70, size: 14),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          home.greeting,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ── Banners ──────────────────────────────────────────
            if (home.banners.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 10, bottom: 6),
                  child: HomeBannerSlider(banners: home.banners),
                ),
              ),

            // ── Categories strip ──────────────────────────────────
            if (home.categories.isNotEmpty) ...[
              const _SectionHeader(title: 'Shop by Category'),
              SliverToBoxAdapter(
                child: CategoryChipRow(
                  categories: home.categories,
                  onTap: (cat) => context.push('/search',
                      extra: ProductQuery(categoryId: cat.id, title: cat.name)),
                ),
              ),
            ],

            // ── Recently viewed (personalised) ───────────────────
            if (home.recentlyViewed.isNotEmpty) ...[
              const _SectionHeader(title: '🕘 Recently Viewed'),
              SliverToBoxAdapter(
                child: _HorizontalProductList(products: home.recentlyViewed),
              ),
            ],

            // ── Deals of the Day ─────────────────────────────────
            if (home.dealsOfTheDay.isNotEmpty) ...[
              const _SectionHeader(title: '⚡ Deals of the Day'),
              SliverToBoxAdapter(
                child: _HorizontalProductList(products: home.dealsOfTheDay),
              ),
            ],

            // ── Featured ─────────────────────────────────────────
            if (home.featured.isNotEmpty) ...[
              const _SectionHeader(title: '⭐ Featured Products'),
              SliverToBoxAdapter(
                child: _HorizontalProductList(products: home.featured),
              ),
            ],

            // ── New arrivals ──────────────────────────────────────
            if (home.newArrivals.isNotEmpty) ...[
              const _SectionHeader(title: '🆕 New Arrivals'),
              SliverToBoxAdapter(
                child: _HorizontalProductList(products: home.newArrivals),
              ),
            ],

            // ── Top selling ───────────────────────────────────────
            if (home.topSelling.isNotEmpty) ...[
              const _SectionHeader(title: '🔥 Top Selling'),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                sliver: SliverGrid(
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    mainAxisExtent: 260,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => ProductGridCard(
                      product: home.topSelling[i],
                      onTap: () => context.push('/product/${home.topSelling[i].id}'),
                    ),
                    childCount: home.topSelling.length,
                  ),
                ),
              ),
            ],

            // ── Most ordered (real order aggregate) ───────────────
            if (home.mostOrdered.isNotEmpty) ...[
              const _SectionHeader(title: '🏆 Most Ordered'),
              SliverToBoxAdapter(
                child: _HorizontalProductList(products: home.mostOrdered),
              ),
            ],

            // ── Most viewed ───────────────────────────────────────
            if (home.mostViewed.isNotEmpty) ...[
              const _SectionHeader(title: '👀 Most Viewed'),
              SliverToBoxAdapter(
                child: _HorizontalProductList(products: home.mostViewed),
              ),
            ],

            // ── Recommended for you ───────────────────────────────
            if (home.recommended.isNotEmpty) ...[
              const _SectionHeader(title: '💡 Recommended for You'),
              SliverToBoxAdapter(
                child: _HorizontalProductList(products: home.recommended),
              ),
            ],

            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }
}

class _HorizontalProductList extends StatelessWidget {
  final List<ProductModel> products;
  const _HorizontalProductList({required this.products});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 260,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: products.length,
        itemBuilder: (_, i) => ProductCard(
          product: products[i],
          onTap: () => context.push('/product/${products[i].id}'),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 18, 14, 8),
          child: Text(
            title,
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark),
          ),
        ),
      );
}

// ── Loading skeleton ──────────────────────────────────────────────────────────

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFE0E0E0),
      highlightColor: const Color(0xFFF5F5F5),
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // App bar placeholder
            Container(height: 80, color: Colors.white),
            const SizedBox(height: 10),
            // Banner placeholder
            Container(
                margin: const EdgeInsets.symmetric(horizontal: 12),
                height: 180,
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10))),
            const SizedBox(height: 16),
            // Category chips
            SizedBox(
              height: 56,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: 5,
                itemBuilder: (_, __) => Container(
                    margin: const EdgeInsets.only(right: 10),
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                        color: Colors.white, shape: BoxShape.circle)),
              ),
            ),
            const SizedBox(height: 20),
            // Product cards row
            SizedBox(
              height: 240,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: 3,
                itemBuilder: (_, __) => Container(
                  margin: const EdgeInsets.only(right: 8),
                  width: 158,
                  height: 240,
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Account tab ───────────────────────────────────────────────────────────────

class _AccountTab extends ConsumerWidget {
  const _AccountTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).value;

    if (user == null) {
      // Guest — prompt to sign in.
      return Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          backgroundColor: AppColors.dark,
          title: const Text('My Account',
              style: TextStyle(color: Colors.white, fontSize: 18)),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.person_outline, size: 72, color: Colors.grey.shade300),
                const SizedBox(height: 12),
                const Text("You're browsing as a guest",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                const Text('Sign in to shop, track orders, and save your wishlist.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: AppColors.textGrey)),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () => context.push('/login'),
                    child: const Text('Sign in / Create account',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
                const SizedBox(height: 20),
                // Policies stay reachable without an account.
                TextButton.icon(
                  icon: const Icon(Icons.policy_outlined, size: 18),
                  label: const Text('Legal & Policies'),
                  style: TextButton.styleFrom(foregroundColor: AppColors.textGrey),
                  onPressed: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const LegalHubScreen())),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.support_agent_outlined, size: 18),
                  label: const Text('Contact Us'),
                  style: TextButton.styleFrom(foregroundColor: AppColors.textGrey),
                  onPressed: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const ContactUsScreen())),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.dark,
        title: const Text('My Account',
            style: TextStyle(color: Colors.white, fontSize: 18)),
      ),
      body: ListView(
        children: [
          // Profile header
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: AppColors.dark,
                  child: Text(
                    user.name.isNotEmpty == true
                        ? user.name[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 24,
                        fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600)),
                      Text(user.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 13, color: AppColors.textGrey)),
                      Container(
                        margin: const EdgeInsets.only(top: 4),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          user.role,
                          style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.dark,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Menu items
          _AccountMenuItem(
            icon: Icons.person_outline,
            label: 'Edit Profile',
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ProfileEditScreen())),
          ),
          _AccountMenuItem(
            icon: Icons.receipt_long_outlined,
            label: 'My Orders',
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const OrdersScreen())),
          ),
          _AccountMenuItem(
            icon: Icons.location_on_outlined,
            label: 'Saved Addresses',
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const AddressListScreen())),
          ),
          _AccountMenuItem(
            icon: Icons.favorite_outline,
            label: 'Wishlist',
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const WishlistScreen())),
          ),
          if (user.role == 'ADMIN') ...[
            const Divider(height: 1),
            _AccountMenuItem(
              icon: Icons.bar_chart,
              label: 'Analytics Dashboard',
              onTap: () => context.push('/analytics'),
            ),
          ],
          const Divider(height: 1),
          _AccountMenuItem(
            icon: Icons.support_agent_outlined,
            label: 'Contact Us',
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ContactUsScreen())),
          ),
          _AccountMenuItem(
            icon: Icons.policy_outlined,
            label: 'Legal & Policies',
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const LegalHubScreen())),
          ),
          const Divider(height: 1),
          _AccountMenuItem(
            icon: Icons.logout,
            label: 'Sign Out',
            textColor: AppColors.error,
            iconColor: AppColors.error,
            onTap: () async {
              await ref.read(authProvider.notifier).logout();
              if (context.mounted) context.go('/login');
            },
          ),
        ],
      ),
    );
  }
}

class _AccountMenuItem extends StatelessWidget {
  final IconData  icon;
  final String    label;
  final Color     textColor;
  final Color     iconColor;
  final VoidCallback onTap;

  const _AccountMenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.textColor = AppColors.textDark,
    this.iconColor = AppColors.textGrey,
  });

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              children: [
                Icon(icon, size: 20, color: iconColor),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(label,
                      style: TextStyle(
                          fontSize: 14, color: textColor)),
                ),
                Icon(Icons.chevron_right,
                    size: 18, color: Colors.grey.shade400),
              ],
            ),
          ),
        ),
      );
}

// ── Shared error view ─────────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  final String    message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off_outlined,
                  size: 56, color: AppColors.textGrey),
              const SizedBox(height: 12),
              Text(message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: AppColors.textGrey, fontSize: 14)),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
}
