import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/constants/app_colors.dart';
import '../../home/widgets/product_card.dart';
import '../models/product_query.dart';
import '../providers/search_provider.dart';
import '../widgets/filter_sort_sheet.dart';

/// Unified search + browse results. Reached with an optional [ProductQuery]:
/// empty (search entry, field focused), or scoped to a category/department.
class SearchResultsScreen extends ConsumerStatefulWidget {
  final ProductQuery initial;
  final bool autofocus;
  const SearchResultsScreen({
    super.key,
    this.initial = const ProductQuery(),
    this.autofocus = false,
  });

  @override
  ConsumerState<SearchResultsScreen> createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends ConsumerState<SearchResultsScreen> {
  late ProductQuery _ctx; // stable provider key (q / category / department)
  late final TextEditingController _searchCtrl;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _ctx = widget.initial;
    _searchCtrl = TextEditingController(text: _ctx.q ?? '');
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 300) {
      ref.read(searchProvider(_ctx).notifier).loadMore();
    }
  }

  void _submitSearch(String text) {
    final q = text.trim();
    setState(() {
      _ctx = ProductQuery(q: q.isEmpty ? null : q);
    });
  }

  Future<void> _openSort(SearchNotifier notifier, ProductQuery current) async {
    final picked = await showSortSheet(context, current.sort);
    if (picked != null) notifier.applyQuery(current.copyWith(sort: picked));
  }

  Future<void> _openFilter(
      SearchNotifier notifier, ProductQuery current, Facets? facets) async {
    final refined = await showFilterSheet(context, current, facets);
    if (refined != null) notifier.applyQuery(refined);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(searchProvider(_ctx));
    final notifier = ref.read(searchProvider(_ctx).notifier);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.dark,
        titleSpacing: 0,
        title: Container(
          height: 38,
          margin: const EdgeInsets.only(right: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
          ),
          child: TextField(
            controller: _searchCtrl,
            autofocus: widget.autofocus,
            textInputAction: TextInputAction.search,
            onSubmitted: _submitSearch,
            style: const TextStyle(fontSize: 14, color: AppColors.textDark),
            decoration: InputDecoration(
              hintText: 'Search KMR marketplace',
              hintStyle: const TextStyle(color: AppColors.textGrey, fontSize: 13),
              prefixIcon: const Icon(Icons.search, color: AppColors.textGrey, size: 20),
              suffixIcon: _searchCtrl.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close, size: 18, color: AppColors.textGrey),
                      onPressed: () {
                        _searchCtrl.clear();
                        _submitSearch('');
                      },
                    ),
              border: InputBorder.none,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          _SortFilterBar(
            total: state.total,
            loading: state.loading,
            sortLabel: state.query.sort.label,
            filterCount: state.query.activeFilterCount,
            onSort: () => _openSort(notifier, state.query),
            onFilter: () => _openFilter(notifier, state.query, state.facets),
          ),
          const Divider(height: 1),
          Expanded(child: _body(state, notifier)),
        ],
      ),
    );
  }

  Widget _body(SearchState state, SearchNotifier notifier) {
    if (state.loading) return const _GridSkeleton();

    if (state.error != null && state.products.isEmpty) {
      return _CenteredMessage(
        icon: Icons.wifi_off_outlined,
        message: state.error!,
        actionLabel: 'Retry',
        onAction: notifier.reload,
      );
    }

    if (state.products.isEmpty) {
      return _CenteredMessage(
        icon: Icons.search_off,
        message: _ctx.q != null
            ? 'No results for "${_ctx.q}".\nTry a different search or fewer filters.'
            : 'No products match these filters.',
        actionLabel: state.query.hasActiveFilters ? 'Clear filters' : null,
        onAction: state.query.hasActiveFilters
            ? () => notifier.applyQuery(state.query.clearedFilters())
            : null,
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: notifier.reload,
      child: GridView.builder(
        controller: _scroll,
        padding: const EdgeInsets.all(10),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          mainAxisExtent: 262,
        ),
        itemCount: state.products.length + (state.hasMore ? 2 : 0),
        itemBuilder: (_, i) {
          if (i >= state.products.length) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: AppColors.primary),
                ),
              ),
            );
          }
          return ProductGridCard(
            product: state.products[i],
            onTap: () => context.push('/product/${state.products[i].id}'),
          );
        },
      ),
    );
  }
}

class _SortFilterBar extends StatelessWidget {
  final int total;
  final bool loading;
  final String sortLabel;
  final int filterCount;
  final VoidCallback onSort;
  final VoidCallback onFilter;

  const _SortFilterBar({
    required this.total,
    required this.loading,
    required this.sortLabel,
    required this.filterCount,
    required this.onSort,
    required this.onFilter,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              loading ? 'Searching…' : '$total result${total == 1 ? '' : 's'}',
              style: const TextStyle(fontSize: 12, color: AppColors.textGrey),
            ),
          ),
          _BarButton(icon: Icons.swap_vert, label: sortLabel, onTap: onSort),
          Container(width: 1, height: 20, color: AppColors.border),
          _BarButton(
            icon: Icons.tune,
            label: filterCount > 0 ? 'Filter ($filterCount)' : 'Filter',
            highlighted: filterCount > 0,
            onTap: onFilter,
          ),
        ],
      ),
    );
  }
}

class _BarButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool highlighted;
  final VoidCallback onTap;
  const _BarButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = highlighted ? AppColors.primary : AppColors.textDark;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 120),
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 12,
                      color: color,
                      fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }
}

class _CenteredMessage extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  const _CenteredMessage({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 56, color: AppColors.textGrey),
              const SizedBox(height: 12),
              Text(message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textGrey, fontSize: 14)),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 16),
                ElevatedButton(onPressed: onAction, child: Text(actionLabel!)),
              ],
            ],
          ),
        ),
      );
}

class _GridSkeleton extends StatelessWidget {
  const _GridSkeleton();
  @override
  Widget build(BuildContext context) => Shimmer.fromColors(
        baseColor: const Color(0xFFE0E0E0),
        highlightColor: const Color(0xFFF5F5F5),
        child: GridView.builder(
          padding: const EdgeInsets.all(10),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            mainAxisExtent: 262,
          ),
          itemCount: 6,
          itemBuilder: (_, _) => Container(
            decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(8)),
          ),
        ),
      );
}
