import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_responsive.dart';
import '../../../core/widgets/vr_skeletons.dart';
import '../../auth/models/home_model.dart';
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
  int _group = 0;
  bool _shopsSelected = false;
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
    final c = context.vr;
    final tree = ref.watch(categoryTreeProvider);

    return Scaffold(
      backgroundColor: c.page,
      appBar: AppBar(
        elevation: 0,
        toolbarHeight: 64,
        title: Material(
          color: c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: c.line, width: 0.85),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => context.push('/search'),
            child: SizedBox(
              height: 46,
              child: Row(
                children: [
                  const SizedBox(width: 14),
                  Icon(Icons.search_rounded, color: c.actionAccent, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Search products, brands and more',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: c.muted, fontSize: 14, fontWeight: FontWeight.w400),
                    ),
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
          if (groups.isEmpty) {
            return const EmptyState(
              icon: Icons.category_outlined,
              title: 'No categories available',
              message: 'Categories will appear here once added.',
            );
          }
          final g = groups[_group.clamp(0, groups.length - 1)];
          final all = CategoryModel(id: -g.group.id, name: 'All');

          return Column(children: [
            Container(
              color: c.card,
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
                Container(
                  width: 90,
                  color: c.surface,
                  child: ListView(children: [
                    CategorySidebarItem(
                      category: const CategoryModel(id: 0, name: 'Shops'),
                      icon: Icons.storefront_rounded,
                      isSelected: _shopsSelected,
                      onTap: _selectShops,
                    ),
                    CategorySidebarItem(
                      category: all,
                      isSelected: !_shopsSelected && _categoryId == null,
                      onTap: () => _selectCategory(null),
                    ),
                    for (final cat in g.children)
                      CategorySidebarItem(
                        category: cat,
                        isSelected: !_shopsSelected && _categoryId == cat.id,
                        onTap: () => _selectCategory(cat.id),
                      ),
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
                              : g.children.firstWhere((cat) => cat.id == _categoryId, orElse: () => all).name,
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

class _GroupPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const _GroupPill({required this.label, required this.icon, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Padding(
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
              gradient: selected ? (c.isDark ? Brand.buttonDark : Brand.button) : null,
              color: selected ? null : c.accentTile,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: selected ? Colors.transparent : c.line.withValues(alpha: 0.75), width: 0.85),
              boxShadow: selected
                  ? [BoxShadow(color: c.actionDeep.withValues(alpha: 0.22), blurRadius: 10, offset: const Offset(0, 3))]
                  : null,
            ),
            alignment: Alignment.center,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 16, color: selected ? Colors.white : c.actionAccent),
              const SizedBox(width: 6),
              Text(label,
                  style: TextStyle(
                      fontSize: 13, fontWeight: selected ? FontWeight.w700 : FontWeight.w600, color: selected ? Colors.white : c.ink)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _CategoryProductGrid extends ConsumerWidget {
  final int? categoryId;
  final int? departmentId;
  final String categoryName;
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
    final c = context.vr;
    final provider = departmentId != null ? departmentProductsProvider(departmentId!) : categoryProductsProvider(categoryId);
    final state = ref.watch(provider);

    if (state.products.isEmpty && state.loading) {
      return const VrProductGridSkeleton(count: 6, cardHeight: kProductCardHeight);
    }

    if (state.products.isEmpty && state.error != null) {
      return EmptyState(
        icon: Icons.error_outline_rounded,
        title: "Couldn't load $categoryName",
        message: state.error!,
        actionLabel: 'Retry',
        onAction: () => ref.read(provider.notifier).refresh(),
        isError: true,
      );
    }

    if (state.products.isEmpty) {
      return EmptyState(
        icon: Icons.inventory_2_outlined,
        title: 'Nothing in $categoryName yet',
        message: 'New products are added often. Check back soon.',
      );
    }

    return LayoutBuilder(builder: (_, constraints) {
      final cols = vrGridColumns(constraints.maxWidth);
      return GridView.builder(
        controller: scrollController,
        padding: const EdgeInsets.all(10),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: cols,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          mainAxisExtent: kProductCardHeight,
        ),
        itemCount: state.products.length + (state.hasMore ? 1 : 0),
        itemBuilder: (_, i) {
          if (i == state.products.length) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: CircularProgressIndicator(strokeWidth: 2, color: c.accent),
              ),
            );
          }
          return ProductGridCard(
            product: state.products[i],
            onTap: () => context.push('/product/${state.products[i].id}'),
          );
        },
      );
    });
  }
}

class _CategoriesSkeleton extends StatelessWidget {
  const _CategoriesSkeleton();

  @override
  Widget build(BuildContext context) {
    return VrShimmer(
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Column(
              children: List.generate(
                6,
                (_) => const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: VrSkeletonBox(height: 62, radius: 12),
                ),
              ),
            ),
          ),
          const VerticalDivider(width: 1),
          const Expanded(child: VrProductGridSkeleton(count: 6, cardHeight: kProductCardHeight)),
        ],
      ),
    );
  }
}

class _ShopListPane extends ConsumerWidget {
  const _ShopListPane();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.vr;
    final shops = ref.watch(shopsProvider);
    return shops.view(
      loading: () => const VrListSkeleton(count: 5, itemHeight: 74),
      error: (e, _) => ErrorView(error: e, title: "Couldn't load shops", onRetry: () => ref.invalidate(shopsProvider)),
      data: (list) {
        if (list.isEmpty) {
          return const EmptyState(
            icon: Icons.storefront_outlined,
            title: 'No shops available',
            message: 'Verified partner shops in your area will appear here.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, i) {
            final s = list[i];
            return AppCard(
              padding: const EdgeInsets.all(12),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ShopScreen(shop: s))),
              child: Row(children: [
                if (s.logoUrl != null && s.logoUrl!.isNotEmpty)
                  VrImage(url: s.logoUrl, width: 48, height: 48, fit: BoxFit.cover, radius: 12, studioWell: true)
                else
                  _fallback(context, s.name),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Flexible(
                        child: Text(s.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: c.ink)),
                      ),
                      if (s.isOfficial) ...[
                        const SizedBox(width: 5),
                        Icon(Icons.verified_rounded, size: 15, color: c.accentDeep),
                      ],
                    ]),
                    if (s.tagline != null)
                      Text(s.tagline!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: c.muted)),
                    const SizedBox(height: 3),
                    Row(children: [
                      Icon(Icons.star_rounded, size: 14, color: c.accent),
                      const SizedBox(width: 2),
                      Text(s.rating.toStringAsFixed(1), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.ink)),
                      if (s.city != null) ...[
                        const SizedBox(width: 8),
                        Text(s.city!, style: TextStyle(fontSize: 11.5, color: c.muted)),
                      ],
                      if (s.menuPdfUrl != null && s.menuPdfUrl!.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: c.accentTile,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.picture_as_pdf_rounded, size: 11, color: c.accentDeep),
                              const SizedBox(width: 3),
                              Text('Menu PDF', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: c.accentDeep)),
                            ],
                          ),
                        ),
                      ],
                    ]),
                  ]),
                ),
                Icon(Icons.chevron_right_rounded, color: c.faint),
              ]),
            );
          },
        );
      },
    );
  }

  Widget _fallback(BuildContext context, String name) {
    final c = context.vr;
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(color: c.accentTile, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.accentLine)),
      alignment: Alignment.center,
      child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: TextStyle(color: c.accentDeep, fontSize: 19, fontWeight: FontWeight.w700)),
    );
  }
}
