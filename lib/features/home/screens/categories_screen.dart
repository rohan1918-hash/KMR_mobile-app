import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/brand.dart';
import '../../auth/models/home_model.dart';
import '../../auth/providers/home_provider.dart';
import '../../shop/providers/shop_provider.dart';
import '../../shop/screens/shop_screen.dart';
import '../widgets/category_grid.dart';
import '../widgets/product_card.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/brand_widgets.dart';

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  /// Which group is open; null = the Shops list.
  int _group = 0;
  bool _shopsSelected = false;
  /// Which sub-category in the group; null = "All" (the whole group).
  int? _categoryId;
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
    if (_productScroll.position.pixels >= _productScroll.position.maxScrollExtent - 200) {
      final groups = ref.read(categoryTreeProvider).valueOrNull;
      if (groups == null || groups.isEmpty) return;
      if (_categoryId != null) {
        ref.read(categoryProductsProvider(_categoryId).notifier).loadMore();
      } else {
        ref.read(departmentProductsProvider(groups[_group].group.id).notifier).loadMore();
      }
    }
  }

  void _selectGroup(int i) {
    setState(() {
      _shopsSelected = false;
      _group = i;
      _categoryId = null;
    });
    if (_productScroll.hasClients) _productScroll.jumpTo(0);
  }

  void _selectShops() => setState(() => _shopsSelected = true);

  void _selectCategory(int? id) {
    if (!_shopsSelected && _categoryId == id) return;
    setState(() {
      _shopsSelected = false;
      _categoryId = id;
    });
    if (_productScroll.hasClients) _productScroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final tree = ref.watch(categoryTreeProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        elevation: 0,
        toolbarHeight: 64,
        title: Material(
          color: Brand.page,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Brand.line),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => context.push('/search'),
            child: const SizedBox(
              height: 46,
              child: Row(
                children: [
                  SizedBox(width: 14),
                  Icon(Icons.search_rounded, color: Brand.muted, size: 22),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text('Search products, brands and more',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Brand.faint, fontSize: 14)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: tree.view(
        loading: () => const _CategoriesSkeleton(),
        error: (e, _) => ErrorView(error: e, title: "Couldn't load categories", onRetry: () => ref.invalidate(categoryTreeProvider)),
        data: (groups) {
          if (groups.isEmpty) return const Center(child: Text('No categories available'));
          final g = groups[_group.clamp(0, groups.length - 1)];
          final all = CategoryModel(id: -g.group.id, name: 'All');

          return Column(children: [
            // ── Groups: Grocery & Kitchen · Snacks & Drinks · … · Shops ──
            SizedBox(
              height: 58,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                children: [
                  for (var i = 0; i < groups.length; i++)
                    _GroupPill(
                      label: groups[i].group.name,
                      icon: categoryIcon(groups[i].group.name),
                      selected: !_shopsSelected && i == _group,
                      onTap: () => _selectGroup(i),
                    ),
                  _GroupPill(
                    label: 'Shops',
                    icon: Icons.storefront_rounded,
                    selected: _shopsSelected,
                    onTap: _selectShops,
                  ),
                ],
              ),
            ),
            const Divider(height: 1, thickness: 1),
            Expanded(
              child: Row(children: [
                      // ── Left: Shops first, then the group's "All" and sub-categories ──
                      SizedBox(
                        width: 88,
                        child: ListView(children: [
                          CategorySidebarItem(
                              category: const CategoryModel(id: 0, name: 'Shops'),
                              icon: Icons.storefront_rounded,
                              isSelected: _shopsSelected,
                              onTap: _selectShops),
                          CategorySidebarItem(category: all, isSelected: !_shopsSelected && _categoryId == null, onTap: () => _selectCategory(null)),
                          for (final c in g.children)
                            CategorySidebarItem(category: c, isSelected: !_shopsSelected && _categoryId == c.id, onTap: () => _selectCategory(c.id)),
                        ]),
                      ),
                      const VerticalDivider(width: 1, thickness: 1),
                      Expanded(
                        child: _shopsSelected
                            ? const _ShopListPane()
                            : _CategoryProductGrid(
                          key: ValueKey('${g.group.id}/$_categoryId'),
                          categoryId: _categoryId,
                          departmentId: _categoryId == null ? g.group.id : null,
                          categoryName: _categoryId == null
                              ? g.group.name
                              : g.children.firstWhere((c) => c.id == _categoryId, orElse: () => all).name,
                          scrollController: _productScroll,
                        ),
                      ),
                    ]),
            ),
          ]);
        },
      ),
    );
  }
}

/// A group in the strip at the top of the Categories tab.
class _GroupPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const _GroupPill({required this.label, required this.icon, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Semantics(
          button: true,
          selected: selected,
          child: GestureDetector(
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                gradient: selected ? Brand.button : null,
                color: selected ? null : Colors.white,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: selected ? Colors.transparent : Brand.line),
                boxShadow: selected
                    ? [BoxShadow(color: Brand.violet.withValues(alpha: .25), blurRadius: 10, offset: const Offset(0, 4))]
                    : null,
              ),
              alignment: Alignment.center,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, size: 17, color: selected ? Colors.white : Brand.violet),
                const SizedBox(width: 6),
                Text(label,
                    style: TextStyle(
                        fontSize: 13, fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                        color: selected ? Colors.white : Brand.inkSoft)),
              ]),
            ),
          ),
        ),
      );
}

// ── Product grid for a sub-category, or a whole group ────────────────────────

class _CategoryProductGrid extends ConsumerWidget {
  final int?           categoryId;
  final int?           departmentId;
  final String         categoryName;
  final ScrollController scrollController;

  const _CategoryProductGrid({
    super.key,
    required this.categoryId,
    required this.departmentId,
    required this.categoryName,
    required this.scrollController,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = departmentId != null
        ? departmentProductsProvider(departmentId!)
        : categoryProductsProvider(categoryId);
    final state = ref.watch(provider);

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
              onPressed: () => ref.read(provider.notifier).refresh(),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (state.products.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.inventory_2_outlined, size: 56, color: Colors.grey.shade300),
              const SizedBox(height: 8),
              Text('Nothing in $categoryName yet',
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.textGrey, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              const Text('New products are added often. Check back soon.',
                  textAlign: TextAlign.center, style: TextStyle(color: AppColors.textGrey, fontSize: 12)),
            ],
          ),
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
        mainAxisExtent: kProductCardHeight,
      ),
      itemCount: state.products.length + (state.hasMore ? 1 : 0),
      itemBuilder: (_, i) {
        if (i == state.products.length) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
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
      baseColor: AppColors.border,
      highlightColor: AppColors.fill,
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
                mainAxisExtent: kProductCardHeight,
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
        baseColor: AppColors.border,
        highlightColor: AppColors.fill,
        child: GridView.builder(
          padding: const EdgeInsets.all(8),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            mainAxisExtent: kProductCardHeight,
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

// ── Right pane: the list of shops ─────────────────────────────────────────────

class _ShopListPane extends ConsumerWidget {
  const _ShopListPane();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shops = ref.watch(shopsProvider);
    return shops.view(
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
        width: 46, height: 46, color: AppColors.fill,
        alignment: Alignment.center,
        child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?',
            style: const TextStyle(
                color: AppColors.primary, fontSize: 20, fontWeight: FontWeight.w700)),
      );
}
