import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_responsive.dart';
import '../../../core/widgets/vr_skeletons.dart';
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
  late ProductQuery _ctx;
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

  Future<void> _openFilter(SearchNotifier notifier, ProductQuery current, Facets? facets) async {
    final refined = await showFilterSheet(context, current, facets);
    if (refined != null) notifier.applyQuery(refined);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final state = ref.watch(searchProvider(_ctx));
    final notifier = ref.read(searchProvider(_ctx).notifier);

    final title = _ctx.q == null ? _ctx.title : null;

    return Scaffold(
      backgroundColor: c.page,
      appBar: AppBar(
        backgroundColor: c.card,
        titleSpacing: 0,
        toolbarHeight: 64,
        leading: Navigator.canPop(context)
            ? IconButton(
                tooltip: 'Back',
                icon: Icon(Icons.arrow_back_rounded, color: c.ink),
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
    final c = context.vr;
    if (state.loading) return const VrProductGridSkeleton(count: 6, cardHeight: kProductCardHeight);

    if (state.error != null && state.products.isEmpty) {
      return EmptyState(
        icon: Icons.wifi_off_rounded,
        title: "Couldn't load results",
        message: state.error!,
        actionLabel: 'Retry',
        onAction: notifier.reload,
        isError: true,
      );
    }

    if (state.products.isEmpty) {
      return EmptyState(
        icon: Icons.search_off_rounded,
        title: _ctx.q != null ? 'No matches found' : 'No products match',
        message: _ctx.q != null
            ? 'No results for "${_ctx.q}".\nTry a different search or fewer filters.'
            : 'No products match these filters.',
        actionLabel: state.query.hasActiveFilters ? 'Clear filters' : null,
        onAction: state.query.hasActiveFilters ? () => notifier.applyQuery(state.query.clearedFilters()) : null,
      );
    }

    return RefreshIndicator(
      color: c.accent,
      onRefresh: notifier.reload,
      child: LayoutBuilder(builder: (_, constraints) {
        final cols = vrGridColumns(constraints.maxWidth);
        return GridView.builder(
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: kProductCardHeight,
          ),
          itemCount: state.products.length + (state.hasMore ? 2 : 0),
          itemBuilder: (_, i) {
            if (i >= state.products.length) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: c.accent)),
                ),
              );
            }
            return ProductGridCard(
              product: state.products[i],
              onTap: () => context.push('/product/${state.products[i].id}'),
            );
          },
        );
      }),
    );
  }
}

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
    final c = context.vr;
    final r = BorderRadius.circular(14);
    OutlineInputBorder border(Color color, [double w = 1]) =>
        OutlineInputBorder(borderRadius: r, borderSide: BorderSide(color: color, width: w));
    return SizedBox(
      height: 46,
      child: TextField(
        controller: controller,
        autofocus: autofocus,
        textInputAction: TextInputAction.search,
        onSubmitted: onSubmitted,
        onChanged: (_) => onChanged(),
        cursorColor: c.actionAccent,
        style: TextStyle(fontSize: 14.5, color: c.ink, fontWeight: FontWeight.w500),
        decoration: InputDecoration(
          hintText: 'Search products, brands and more',
          hintStyle: TextStyle(color: c.muted, fontSize: 14, fontWeight: FontWeight.w400),
          filled: true,
          fillColor: c.accentTile,
          prefixIcon: Icon(Icons.search_rounded, color: c.actionAccent, size: 21),
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear',
                  icon: Icon(Icons.cancel_rounded, size: 20, color: c.muted),
                  onPressed: onClear,
                ),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          enabledBorder: border(c.line.withValues(alpha: 0.85), 0.85),
          focusedBorder: border(c.actionAccent, 1.4),
          border: border(c.line.withValues(alpha: 0.85), 0.85),
        ),
      ),
    );
  }
}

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
    final c = context.vr;
    final count = loading ? 'Searching…' : '$total ${total == 1 ? 'item' : 'items'}';
    return Container(
      decoration: BoxDecoration(color: c.card, border: Border(bottom: BorderSide(color: c.line))),
      padding: const EdgeInsets.fromLTRB(16, 4, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              if (title != null)
                Text(title!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.ink)),
              Text(count, style: TextStyle(fontSize: 12.5, color: c.muted)),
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
    final c = context.vr;
    final on = count > 0;
    return Material(
      color: on ? c.accentTile : c.surface,
      shape: StadiumBorder(side: BorderSide(color: on ? c.actionAccent : c.line.withValues(alpha: 0.85), width: 0.85)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 17, color: on ? c.actionAccent : c.inkSoft),
            const SizedBox(width: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 110),
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: on ? c.actionAccent : c.ink)),
            ),
            if (on) ...[
              const SizedBox(width: 6),
              Container(
                width: 18,
                height: 18,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: c.actionAccent, shape: BoxShape.circle),
                child: Text('$count', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white)),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}
