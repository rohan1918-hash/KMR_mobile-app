import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/constants/app_colors.dart';
import '../../auth/providers/home_provider.dart';
import '../widgets/category_grid.dart';
import '../widgets/product_card.dart';

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  int _selectedIndex = 0;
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
    if (_productScroll.position.pixels >=
        _productScroll.position.maxScrollExtent - 200) {
      final home = ref.read(homeProvider).value;
      if (home == null || home.categories.isEmpty) return;
      final catId = home.categories[_selectedIndex].id;
      ref.read(categoryProductsProvider(catId).notifier).loadMore();
    }
  }

  void _selectCategory(int index) {
    if (_selectedIndex == index) return;
    setState(() => _selectedIndex = index);
    _productScroll.jumpTo(0);
  }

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
              // ── Left sidebar ────────────────────────────────────
              SizedBox(
                width: 88,
                child: ListView.builder(
                  itemCount: home.categories.length,
                  itemBuilder: (_, i) => CategorySidebarItem(
                    category: home.categories[i],
                    isSelected: i == _selectedIndex,
                    onTap: () => _selectCategory(i),
                  ),
                ),
              ),

              // Divider
              const VerticalDivider(width: 1, thickness: 1),

              // ── Right: product grid ─────────────────────────────
              Expanded(
                child: _CategoryProductGrid(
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
