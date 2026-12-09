import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_modals.dart';
import '../models/product_query.dart';

final _rupee = NumberFormat('#,##,##0', 'en_IN');

/// Sort picker — returns the chosen option, or null if dismissed.
Future<SortOption?> showSortSheet(BuildContext context, SortOption current) {
  return showVrModalSheet<SortOption>(
    context: context,
    title: 'Sort by',
    builder: (ctx) {
      final c = ctx.vr;
      return SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Divider(height: 1),
            ...SortOption.values.map((o) {
              final selected = o == current;
              return ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
                title: Text(o.label,
                    style: TextStyle(
                      fontSize: 14.5,
                      color: selected ? c.accentDeep : c.ink,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    )),
                trailing: selected ? Icon(Icons.check_circle_rounded, color: c.accent, size: 22) : null,
                onTap: () => Navigator.pop(ctx, o),
              );
            }),
            const SizedBox(height: 10),
          ],
        ),
      );
    },
  );
}

/// Filter sheet — returns a refined [ProductQuery], or null if dismissed.
Future<ProductQuery?> showFilterSheet(BuildContext context, ProductQuery query, Facets? facets) {
  return showModalBottomSheet<ProductQuery>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) => _FilterSheet(query: query, facets: facets),
  );
}

class _FilterSheet extends StatefulWidget {
  final ProductQuery query;
  final Facets? facets;
  const _FilterSheet({required this.query, required this.facets});

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late int? _brandId;
  late int? _minDiscount;
  late double? _minRating;
  late RangeValues _price;

  double get _lo => widget.facets?.minPrice ?? 0;
  double get _hi => (widget.facets?.maxPrice ?? 0) > (widget.facets?.minPrice ?? 0)
      ? widget.facets!.maxPrice
      : (widget.facets?.minPrice ?? 0) + 1000;

  @override
  void initState() {
    super.initState();
    _brandId = widget.query.brandId;
    _minDiscount = widget.query.minDiscount;
    _minRating = widget.query.minRating;
    _price = RangeValues(widget.query.minPrice ?? _lo, widget.query.maxPrice ?? _hi);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final brands = widget.facets?.brands ?? const [];
    final priceEnabled = _hi > _lo;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.92,
      minChildSize: 0.5,
      builder: (context, scroll) => Column(
        children: [
          VrSheetHeader(
            title: 'Filters',
            showClose: false,
            trailing: TextButton(
              onPressed: () => setState(() {
                _brandId = null;
                _minDiscount = null;
                _minRating = null;
                _price = RangeValues(_lo, _hi);
              }),
              child: Text('Clear all', style: TextStyle(color: c.accentDeep, fontWeight: FontWeight.w600)),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
              children: [
                if (priceEnabled) ...[
                  _label(context, 'Price'),
                  RangeSlider(
                    values: _price,
                    min: _lo,
                    max: _hi,
                    activeColor: c.accent,
                    inactiveColor: c.line,
                    labels: RangeLabels('₹${_rupee.format(_price.start.round())}', '₹${_rupee.format(_price.end.round())}'),
                    onChanged: (v) => setState(() => _price = v),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('₹${_rupee.format(_price.start.round())}',
                          style: TextStyle(fontSize: 13, color: c.ink, fontWeight: FontWeight.w600)),
                      Text('₹${_rupee.format(_price.end.round())}',
                          style: TextStyle(fontSize: 13, color: c.ink, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 18),
                ],
                if (brands.isNotEmpty) ...[
                  _label(context, 'Brand'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: brands
                        .map((b) => _choice(
                              context,
                              '${b.name} (${b.count})',
                              _brandId == b.id,
                              () => setState(() => _brandId = _brandId == b.id ? null : b.id),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 18),
                ],
                _label(context, 'Minimum discount'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [10, 20, 30, 40, 50]
                      .map((d) => _choice(
                            context,
                            '$d% or more',
                            _minDiscount == d,
                            () => setState(() => _minDiscount = _minDiscount == d ? null : d),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 18),
                _label(context, 'Customer rating'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [4.0, 3.0]
                      .map((r) => _choice(
                            context,
                            '$r★ & up',
                            _minRating == r,
                            () => setState(() => _minRating = _minRating == r ? null : r),
                          ))
                      .toList(),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              child: GradientButton(
                label: 'Show results',
                onPressed: () {
                  final atFullRange = _price.start <= _lo && _price.end >= _hi;
                  Navigator.pop(
                    context,
                    widget.query.copyWith(
                      brandId: _brandId,
                      minDiscount: _minDiscount,
                      minRating: _minRating,
                      minPrice: atFullRange ? null : _price.start,
                      maxPrice: atFullRange ? null : _price.end,
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _label(BuildContext context, String t) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(t, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: context.vr.ink)),
      );

  Widget _choice(BuildContext context, String label, bool selected, VoidCallback onTap) {
    final c = context.vr;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? c.accentTile : c.surface,
          border: Border.all(color: selected ? c.accent : c.line),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label,
            style: TextStyle(
              fontSize: 13,
              color: selected ? c.accentDeep : c.ink,
              fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
            )),
      ),
    );
  }
}
