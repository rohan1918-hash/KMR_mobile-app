import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/brand.dart';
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

    final title = _ctx.q == null ? _ctx.title : null; // a category or collection being browsed

    return Scaffold(
      backgroundColor: Brand.page,
      appBar: AppBar(
        backgroundColor: Colors.white,
        titleSpacing: 0,
        toolbarHeight: 64,
        leading: Navigator.canPop(context)
            ? IconButton(
                tooltip: 'Back',
                icon: const Icon(Icons.arrow_back_rounded, color: Brand.ink),
                onPressed: () => Navigator.maybePop(context),
              )
            : null,
        title: Padding(
          padding: EdgeInsets.only(right: 16, left: Navigator.canPop(context) ? 0 : 16),
          child: _SearchField(
            controller: _searchCtrl,
            autofocus: widget.autofocus,
            onSubmitted: _submitSearch,
            onChanged: () => setState(() {}),
            onClear: () {
              _searchCtrl.clear();
              _submitSearch('');
            },
          ),
        ),
      ),
      body: Column(
        children: [
          _SortFilterBar(
            title: title,
            total: state.total,
            loading: state.loading,
            sortLabel: state.query.sort.label,
            filterCount: state.query.activeFilterCount,
            onSort: () => _openSort(notifier, state.query),
            onFilter: () => _openFilter(notifier, state.query, state.facets),
          ),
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
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          mainAxisExtent: kProductCardHeight,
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

/// Rounded search field: search icon, hint, clear button. No dark frame.
class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final bool autofocus;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onChanged;
  final VoidCallback onClear;
  const _SearchField({
    required this.controller,
    required this.autofocus,
    required this.onSubmitted,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(14);
    OutlineInputBorder border(Color c, [double w = 1]) =>
        OutlineInputBorder(borderRadius: r, borderSide: BorderSide(color: c, width: w));
    return SizedBox(
      height: 46,
      child: TextField(
        controller: controller,
        autofocus: autofocus,
        textInputAction: TextInputAction.search,
        onSubmitted: onSubmitted,
        onChanged: (_) => onChanged(),
        cursorColor: Brand.violet,
        style: const TextStyle(fontSize: 14.5, color: Brand.ink, fontWeight: FontWeight.w500),
        decoration: InputDecoration(
          hintText: 'Search products, brands and more',
          hintStyle: const TextStyle(color: Brand.faint, fontSize: 14, fontWeight: FontWeight.w400),
          filled: true,
          fillColor: Brand.page,
          prefixIcon: const Icon(Icons.search_rounded, color: Brand.muted, size: 22),
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear',
                  icon: const Icon(Icons.cancel_rounded, size: 20, color: Brand.faint),
                  onPressed: onClear,
                ),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          enabledBorder: border(Brand.line),
          focusedBorder: border(Brand.violet, 1.4),
          border: border(Brand.line),
        ),
      ),
    );
  }
}

/// What is being browsed and how many, then Sort and Filters as pill buttons.
class _SortFilterBar extends StatelessWidget {
  final String? title;
  final int total;
  final bool loading;
  final String sortLabel;
  final int filterCount;
  final VoidCallback onSort;
  final VoidCallback onFilter;

  const _SortFilterBar({
    required this.title,
    required this.total,
    required this.loading,
    required this.sortLabel,
    required this.filterCount,
    required this.onSort,
    required this.onFilter,
  });

  @override
  Widget build(BuildContext context) {
    final count = loading ? 'Searching…' : '$total ${total == 1 ? 'item' : 'items'}';
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Brand.line)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 2, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              if (title != null)
                Text(title!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Brand.ink)),
              Text(count, style: const TextStyle(fontSize: 12.5, color: Brand.muted)),
            ]),
          ),
          _PillButton(icon: Icons.swap_vert_rounded, label: sortLabel, onTap: onSort),
          const SizedBox(width: 8),
          _PillButton(icon: Icons.tune_rounded, label: 'Filters', count: filterCount, onTap: onFilter),
        ],
      ),
    );
  }
}

class _PillButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final int count;
  final VoidCallback onTap;
  const _PillButton({required this.icon, required this.label, required this.onTap, this.count = 0});

  @override
  Widget build(BuildContext context) {
    final on = count > 0;
    return Material(
      color: on ? Brand.lavender : Colors.white,
      shape: StadiumBorder(side: BorderSide(color: on ? Brand.lilac : Brand.line)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 17, color: on ? Brand.violet : Brand.inkSoft),
            const SizedBox(width: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 110),
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 12.5, fontWeight: FontWeight.w600, color: on ? Brand.violet : Brand.ink)),
            ),
            if (on) ...[
              const SizedBox(width: 6),
              Container(
                width: 18,
                height: 18,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: Brand.violet, shape: BoxShape.circle),
                child: Text('$count',
                    style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white)),
              ),
            ],
          ]),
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
              Container(
                width: 84,
                height: 84,
                decoration: const BoxDecoration(color: Brand.lavenderTile, shape: BoxShape.circle),
                child: Icon(icon, size: 38, color: Brand.violet),
              ),
              const SizedBox(height: 16),
              Text(message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Brand.muted, fontSize: 14, height: 1.5)),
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
        baseColor: AppColors.border,
        highlightColor: AppColors.fill,
        child: GridView.builder(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: kProductCardHeight,
          ),
          itemCount: 6,
          itemBuilder: (_, _) => Container(
            decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(Brand.radius)),
          ),
        ),
      );
}
