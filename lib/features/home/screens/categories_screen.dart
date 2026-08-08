import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/constants/app_colors.dart';
import '../../auth/providers/home_provider.dart';
import '../../shop/providers/shop_provider.dart';
import '../../shop/screens/shop_screen.dart';
import '../widgets/category_grid.dart';
import '../widgets/product_card.dart';

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  int _selectedIndex = 0;
  bool _shopsSelected = false;
  final ScrollController _productScroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _productScroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _productScroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_shopsSelected) return;
    if (_productScroll.position.pixels >=
        _productScroll.position.maxScrollExtent - 200) {
      final home = ref.read(homeProvider).value;
      if (home == null || home.categories.isEmpty) return;
      final catId = home.categories[_selectedIndex].id;
      ref.read(categoryProductsProvider(catId).notifier).loadMore();
    }
  }

  void _selectCategory(int index) {
    if (!_shopsSelected && _selectedIndex == index) return;
    setState(() {
      _shopsSelected = false;
      _selectedIndex = index;
    });
    if (_productScroll.hasClients) _productScroll.jumpTo(0);
  }

  void _selectShops() => setState(() => _shopsSelected = true);

  @override
  Widget build(BuildContext context) {
    final homeAsync = ref.watch(homeProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.dark,
        elevation: 0,
        title: GestureDetector(
          onTap: () => context.push('/search'),
          child: Container(
            height: 36,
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
                  child: Text('Search in categories',
                      style: TextStyle(
                          color: AppColors.textGrey, fontSize: 13)),
                ),
              ],
            ),
          ),
        ),
      ),
      body: homeAsync.when(
        loading: () => const _CategoriesSkeleton(),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off_outlined,
                  size: 56, color: AppColors.textGrey),
              const SizedBox(height: 8),
              Text(e.toString(),
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.textGrey)),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => ref.invalidate(homeProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (home) {
          if (home.categories.isEmpty) {
            return const Center(child: Text('No categories available'));
          }

          final selectedCat = home.categories[_selectedIndex];

          return Row(
            children: [
              // ── Left sidebar: Shops + categories ────────────────
              SizedBox(
                width: 88,
                child: ListView(
                  children: [
                    _SidebarTile(
                      emoji: '🏬',
                      label: 'Shops',
                      isSelected: _shopsSelected,
                      onTap: _selectShops,
                    ),
                    for (int i = 0; i < home.categories.length; i++)
                      CategorySidebarItem(
                        category: home.categories[i],
                        isSelected: !_shopsSelected && i == _selectedIndex,
                        onTap: () => _selectCategory(i),
                      ),
                  ],
                ),
              ),

              // Divider
              const VerticalDivider(width: 1, thickness: 1),

              // ── Right: shop list OR category product grid ───────
              Expanded(
                child: _shopsSelected
                    ? const _ShopListPane()
                    : _CategoryProductGrid(
                        key: ValueKey(selectedCat.id),
                        categoryId: selectedCat.id,
                        categoryName: selectedCat.name,
                        scrollController: _productScroll,
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ── Product grid for a single category ───────────────────────────────────────

class _CategoryProductGrid extends ConsumerWidget {
  final int            categoryId;
  final String         categoryName;
  final ScrollController scrollController;

  const _CategoryProductGrid({
    super.key,
    required this.categoryId,
    required this.categoryName,
    required this.scrollController,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(categoryProductsProvider(categoryId));

    if (state.products.isEmpty && state.loading) {
      return const _ProductGridSkeleton();
    }

    if (state.products.isEmpty && state.error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(state.error!,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.textGrey)),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () =>
                  ref.read(categoryProductsProvider(categoryId).notifier).refresh(),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (state.products.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.inventory_2_outlined,
                size: 56, color: Colors.grey.shade300),
            const SizedBox(height: 8),
            Text('No products in $categoryName',
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.textGrey)),
          ],
        ),
      );
    }

    return GridView.builder(
      controller: scrollController,
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        mainAxisExtent: 260,
      ),
      itemCount: state.products.length + (state.hasMore ? 1 : 0),
      itemBuilder: (_, i) {
        if (i == state.products.length) {
          // Loading indicator at the bottom
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
          );
        }
        return ProductGridCard(
          product: state.products[i],
          onTap: () => context.push('/product/${state.products[i].id}'),
        );
      },
    );
  }
}

// ── Skeletons ─────────────────────────────────────────────────────────────────

class _CategoriesSkeleton extends StatelessWidget {
  const _CategoriesSkeleton();

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFE0E0E0),
      highlightColor: const Color(0xFFF5F5F5),
      child: Row(
        children: [
          // Sidebar skeleton
          SizedBox(
            width: 88,
            child: Column(
              children: List.generate(
                6,
                (_) => Container(
                  margin: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 8),
                  height: 64,
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6)),
                ),
              ),
            ),
          ),
          const VerticalDivider(width: 1),
          // Product grid skeleton
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(8),
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                mainAxisExtent: 260,
              ),
              itemCount: 6,
              itemBuilder: (_, _) => Container(
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductGridSkeleton extends StatelessWidget {
  const _ProductGridSkeleton();

  @override
  Widget build(BuildContext context) => Shimmer.fromColors(
        baseColor: const Color(0xFFE0E0E0),
        highlightColor: const Color(0xFFF5F5F5),
        child: GridView.builder(
          padding: const EdgeInsets.all(8),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            mainAxisExtent: 260,
          ),
          itemCount: 6,
          itemBuilder: (_, _) => Container(
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8)),
          ),
        ),
      );
}

// ── Generic left-sidebar tile (used for the "Shops" entry) ────────────────────

class _SidebarTile extends StatelessWidget {
  final String emoji;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _SidebarTile({
    required this.emoji,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : const Color(0xFFF3F3F3),
          border: Border(
            left: BorderSide(
              color: isSelected ? AppColors.primary : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(height: 5),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.normal,
                color: isSelected ? AppColors.textDark : AppColors.textGrey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Right pane: the list of shops ─────────────────────────────────────────────

class _ShopListPane extends ConsumerWidget {
  const _ShopListPane();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shops = ref.watch(shopsProvider);
    return shops.when(
      loading: () =>
          const Center(child: CircularProgressIndicator(color: AppColors.primary)),
      error: (e, _) => Center(
        child: TextButton(
          onPressed: () => ref.invalidate(shopsProvider),
          child: const Text('Retry loading shops'),
        ),
      ),
      data: (list) {
        if (list.isEmpty) {
          return const Center(child: Text('No shops available'));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(10),
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            final s = list[i];
            return Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => ShopScreen(shop: s)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: (s.logoUrl != null && s.logoUrl!.isNotEmpty)
                            ? Image.network(s.logoUrl!, width: 46, height: 46,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => _fallback(s.name))
                            : _fallback(s.name),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(s.name,
                                      maxLines: 1, overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 14, fontWeight: FontWeight.w700)),
                                ),
                                if (s.isOfficial) ...[
                                  const SizedBox(width: 4),
                                  const Icon(Icons.verified,
                                      size: 14, color: AppColors.primary),
                                ],
                              ],
                            ),
                            if (s.tagline != null)
                              Text(s.tagline!,
                                  maxLines: 1, overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 11, color: AppColors.textGrey)),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                const Icon(Icons.star,
                                    size: 12, color: AppColors.primary),
                                const SizedBox(width: 2),
                                Text(s.rating.toStringAsFixed(1),
                                    style: const TextStyle(
                                        fontSize: 11, color: AppColors.textDark)),
                                if (s.city != null) ...[
                                  const SizedBox(width: 8),
                                  Text(s.city!,
                                      style: const TextStyle(
                                          fontSize: 11, color: AppColors.textGrey)),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: AppColors.textGrey),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _fallback(String name) => Container(
        width: 46, height: 46, color: AppColors.dark,
        alignment: Alignment.center,
        child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?',
            style: const TextStyle(
                color: AppColors.primary, fontSize: 20, fontWeight: FontWeight.w700)),
      );
}
