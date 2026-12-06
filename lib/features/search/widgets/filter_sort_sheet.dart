import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../models/product_query.dart';

final _rupee = NumberFormat('#,##,##0', 'en_IN');

/// Sort picker — returns the chosen option, or null if dismissed.
Future<SortOption?> showSortSheet(BuildContext context, SortOption current) {
  return showModalBottomSheet<SortOption>(
    context: context,
    backgroundColor: Colors.white,
    // Our own subtle handle is drawn below; the theme's would make two.
    showDragHandle: false,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _SheetHandle(),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Sort by',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ),
          ...SortOption.values.map((o) {
            final selected = o == current;
            return ListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              title: Text(o.label,
                  style: TextStyle(
                      fontSize: 14,
                      color: selected ? AppColors.primary : AppColors.textDark,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.normal)),
              trailing: selected
                  ? const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 22)
                  : null,
              onTap: () => Navigator.pop(ctx, o),
            );
          }),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

/// Filter sheet — returns a refined [ProductQuery], or null if dismissed.
Future<ProductQuery?> showFilterSheet(
    BuildContext context, ProductQuery query, Facets? facets) {
  return showModalBottomSheet<ProductQuery>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    // Our own subtle handle is drawn below; the theme's would make two.
    showDragHandle: false,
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
    _price = RangeValues(
      widget.query.minPrice ?? _lo,
      widget.query.maxPrice ?? _hi,
    );
  }

  @override
  Widget build(BuildContext context) {
    final brands = widget.facets?.brands ?? const [];
    final priceEnabled = _hi > _lo;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.92,
      minChildSize: 0.5,
      builder: (context, scroll) => Column(
        children: [
          const _SheetHandle(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 12, 4),
            child: Row(
              children: [
                const Text('Filters',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const Spacer(),
                TextButton(
                  onPressed: () => setState(() {
                    _brandId = null;
                    _minDiscount = null;
                    _minRating = null;
                    _price = RangeValues(_lo, _hi);
                  }),
                  child: const Text('Clear all',
                      style: TextStyle(color: AppColors.blue)),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              children: [
                if (priceEnabled) ...[
                  _label('Price'),
                  RangeSlider(
                    values: _price,
                    min: _lo,
                    max: _hi,
                    activeColor: AppColors.primary,
                    inactiveColor: AppColors.border,
                    labels: RangeLabels(
                      '₹${_rupee.format(_price.start.round())}',
                      '₹${_rupee.format(_price.end.round())}',
                    ),
                    onChanged: (v) => setState(() => _price = v),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('₹${_rupee.format(_price.start.round())}',
                          style: const TextStyle(fontSize: 13, color: AppColors.textDark, fontWeight: FontWeight.w600)),
                      Text('₹${_rupee.format(_price.end.round())}',
                          style: const TextStyle(fontSize: 13, color: AppColors.textDark, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
                if (brands.isNotEmpty) ...[
                  _label('Brand'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: brands
                        .map((b) => _choice(
                              '${b.name} (${b.count})',
                              _brandId == b.id,
                              () => setState(
                                  () => _brandId = _brandId == b.id ? null : b.id),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                ],
                _label('Minimum discount'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [10, 20, 30, 40, 50]
                      .map((d) => _choice(
                            '$d% or more',
                            _minDiscount == d,
                            () => setState(
                                () => _minDiscount = _minDiscount == d ? null : d),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 16),
                _label('Customer rating'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [4.0, 3.0]
                      .map((r) => _choice(
                            '$r★ & up',
                            _minRating == r,
                            () => setState(
                                () => _minRating = _minRating == r ? null : r),
                          ))
                      .toList(),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: () {
                    final atFullRange =
                        _price.start <= _lo && _price.end >= _hi;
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
                  child: const Text('Show results',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(t,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
      );

  Widget _choice(String label, bool selected, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary.withValues(alpha: 0.15) : Colors.white,
            border: Border.all(
                color: selected ? AppColors.primary : AppColors.border),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(label,
              style: TextStyle(
                  fontSize: 13,
                  color: selected ? AppColors.dark : AppColors.textDark,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.normal)),
        ),
      );
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 10, bottom: 4),
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: AppColors.border,
          borderRadius: BorderRadius.circular(2),
        ),
      );
}
