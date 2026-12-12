import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_modals.dart';
import '../models/coupon_models.dart';
import '../providers/coupon_provider.dart';
import '../services/checkout_service.dart';

/// Shared modal listing all available coupons from GET /api/coupons and applying one.
Future<void> showAvailableCouponsSheet(
  BuildContext context,
  WidgetRef ref,
  double cartTotal, {
  Set<int> cartShopIds = const {},
}) async {
  List<AvailableCoupon> offers;
  try {
    offers = await CheckoutService.availableCoupons();
    ref.invalidate(availableCouponsProvider);
  } catch (_) {
    if (context.mounted) showSnack(context, "Couldn't load offers.", error: true);
    return;
  }
  if (!context.mounted) return;
  final sorted = _prioritizeShopCoupons(offers, cartShopIds);
  await showVrModalSheet<void>(
    context: context,
    title: 'Available offers & coupons',
    builder: (ctx) {
      final c = ctx.vr;
      return SafeArea(
        top: false,
        child: sorted.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(28),
                child: EmptyState(icon: Icons.local_offer_outlined, title: 'No offers available right now'),
              )
            : ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                children: [
                  for (final o in sorted)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: c.accentSoft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: c.accentLine),
                      ),
                      child: Row(children: [
                        Icon(Icons.local_offer_rounded, color: c.accentDeep),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              Text(o.code, style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.6, color: c.ink)),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(6)),
                                child: Text(o.benefitLabel,
                                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: c.accentDeep)),
                              ),
                            ]),
                            if (o.shopName != null && o.shopName!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text('Seller offer · ${o.shopName}',
                                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.accentDeep)),
                              ),
                            if (o.description != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(o.description!, style: TextStyle(fontSize: 12.5, color: c.muted)),
                              ),
                            if (o.minCartValue > 0)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text('On orders above ${rupees(o.minCartValue)}',
                                    style: TextStyle(fontSize: 11.5, color: c.faint)),
                              ),
                          ]),
                        ),
                        TextButton(
                          onPressed: () async {
                            Navigator.pop(ctx);
                            final err = await ref.read(appliedCouponProvider.notifier).apply(o.code, cartTotal);
                            if (err != null && context.mounted) showSnack(context, err, error: true);
                          },
                          child: const Text('Apply'),
                        ),
                      ]),
                    ),
                ],
              ),
      );
    },
  );
}

List<AvailableCoupon> _prioritizeShopCoupons(List<AvailableCoupon> offers, Set<int> shopIds) {
  if (shopIds.isEmpty || offers.length <= 1) return offers;
  final matching = <AvailableCoupon>[];
  final others = <AvailableCoupon>[];
  for (final o in offers) {
    if (o.shopId != null && shopIds.contains(o.shopId)) {
      matching.add(o);
    } else {
      others.add(o);
    }
  }
  return [...matching, ...others];
}

/// Interactive Discounts & Coupons section shared cleanly across Cart and Checkout.
/// Remembers applied/seller coupons across screens and applies server-calculated discounts.
class DiscountAndCouponCard extends ConsumerStatefulWidget {
  final double subtotal;
  final double itemSavings;
  final Set<int> cartShopIds;
  final bool showSavingsSummary;
  final bool wrapInCard;

  const DiscountAndCouponCard({
    super.key,
    required this.subtotal,
    this.itemSavings = 0,
    this.cartShopIds = const {},
    this.showSavingsSummary = true,
    this.wrapInCard = true,
  });

  @override
  ConsumerState<DiscountAndCouponCard> createState() => _DiscountAndCouponCardState();
}

class _DiscountAndCouponCardState extends ConsumerState<DiscountAndCouponCard> {
  final _ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) ref.read(appliedCouponProvider.notifier).syncForSubtotal(widget.subtotal);
    });
  }

  @override
  void didUpdateWidget(covariant DiscountAndCouponCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.subtotal - widget.subtotal).abs() >= 0.01) {
      ref.read(appliedCouponProvider.notifier).syncForSubtotal(widget.subtotal);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _submit([String? explicitCode]) async {
    final raw = explicitCode ?? _ctrl.text;
    if (raw.trim().isEmpty) return;
    FocusScope.of(context).unfocus();
    final err = await ref.read(appliedCouponProvider.notifier).apply(raw, widget.subtotal);
    if (!mounted) return;
    if (err != null) {
      showSnack(context, err, error: true);
    } else {
      _ctrl.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final state = ref.watch(appliedCouponProvider);
    final active = state.activeResult;
    final appliedLines = state.appliedLines;
    final discount = state.discount;
    final totalSaved = widget.itemSavings + discount;
    final appliedCodesSet = state.activeCodes.toSet();
    final offers = _prioritizeShopCoupons(
      ref.watch(availableCouponsProvider).valueOrNull ?? const [],
      widget.cartShopIds,
    ).where((o) => !appliedCodesSet.contains(o.code)).toList();
    final canAddMore = active == null || widget.cartShopIds.length > appliedLines.length;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.wrapInCard) ...[
          Row(children: [
            Icon(Icons.local_offer_outlined, size: 18, color: c.accentDeep),
            const SizedBox(width: 8),
            Expanded(
              child: Text('Discounts & Coupons', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: c.ink)),
            ),
            TextButton(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => showAvailableCouponsSheet(context, ref, widget.subtotal, cartShopIds: widget.cartShopIds),
              child: const Text('View offers', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
            ),
          ]),
          const SizedBox(height: 10),
        ],
        if (widget.showSavingsSummary && totalSaved > 0) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: c.successBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (widget.itemSavings > 0)
                _SavingsLine(label: 'Product discounts', amount: widget.itemSavings),
              if (discount > 0 && active != null) ...[
                if (widget.itemSavings > 0) const SizedBox(height: 4),
                _SavingsLine(label: 'Coupon (${active.code})', amount: discount),
              ],
              if (widget.itemSavings > 0 && discount > 0) ...[
                const Divider(height: 12),
                _SavingsLine(label: 'Total savings on this order', amount: totalSaved, bold: true),
              ],
            ]),
          ),
        ],
        if (active != null && appliedLines.length <= 1) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: c.accentSoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Brand.success.withValues(alpha: 0.45)),
            ),
            child: Row(children: [
              const Icon(Icons.verified_rounded, color: Brand.success, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text("'${active.code}' applied",
                      style: const TextStyle(fontWeight: FontWeight.w800, color: Brand.success, fontSize: 13.5)),
                  const SizedBox(height: 1),
                  Text(
                    active.shopName != null && active.shopName!.isNotEmpty
                        ? 'You save ${rupees(discount)} on ${active.shopName} · Remembered'
                        : 'You save ${rupees(discount)} · Remembered for checkout',
                    style: TextStyle(fontSize: 12, color: c.muted, fontWeight: FontWeight.w500),
                  ),
                ]),
              ),
              TextButton(
                onPressed: () {
                  _ctrl.clear();
                  ref.read(appliedCouponProvider.notifier).remove();
                },
                child: const Text('Remove'),
              ),
            ]),
          ),
        ] else if (active != null && appliedLines.length > 1) ...[
          for (final line in appliedLines) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: c.accentSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Brand.success.withValues(alpha: 0.45)),
              ),
              child: Row(children: [
                const Icon(Icons.verified_rounded, color: Brand.success, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text("'${line.code}' applied",
                        style: const TextStyle(fontWeight: FontWeight.w800, color: Brand.success, fontSize: 13)),
                    Text(
                      line.shopName != null && line.shopName!.isNotEmpty
                          ? '${line.shopName} · −${rupees(line.discount)}'
                          : 'Saved ${rupees(line.discount)}',
                      style: TextStyle(fontSize: 11.5, color: c.muted, fontWeight: FontWeight.w500),
                    ),
                  ]),
                ),
                TextButton(
                  onPressed: () => ref.read(appliedCouponProvider.notifier).removeCode(line.code, widget.subtotal),
                  child: const Text('Remove'),
                ),
              ]),
            ),
          ],
        ],
        if (canAddMore) ...[
          if (active != null) const SizedBox(height: 10),
          if (state.rememberedCode != null && state.lastError != null && state.lastError!.isNotEmpty && active == null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: c.warningBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(children: [
                const Icon(Icons.bookmark_added_outlined, size: 17, color: Brand.warning),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Saved coupon ${state.rememberedCode}: ${state.lastError}',
                    style: const TextStyle(fontSize: 12, color: Brand.warning, fontWeight: FontWeight.w600),
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => ref.read(appliedCouponProvider.notifier).remove(),
                  child: const Text('Clear', style: TextStyle(fontSize: 12)),
                ),
              ]),
            ),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _ctrl,
                textCapitalization: TextCapitalization.characters,
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  hintText: active == null ? 'Enter coupon code' : "Add another seller's coupon",
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 10),
            OutlinedButton(
              onPressed: state.loading ? null : () => _submit(),
              child: state.loading
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Apply'),
            ),
          ]),
          if (offers.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 52,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: offers.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final o = offers[i];
                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: state.loading ? null : () => _submit(o.code),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: c.accentTile,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: c.accentLine),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.confirmation_number_outlined, size: 15, color: c.accentDeep),
                        const SizedBox(width: 6),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${o.code} · ${o.benefitLabel}',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: c.ink, height: 1.15),
                            ),
                            if (o.shopName != null && o.shopName!.isNotEmpty)
                              Text(o.shopName!, style: TextStyle(fontSize: 10.5, color: c.muted, height: 1.15)),
                          ],
                        ),
                      ]),
                    ),
                  );
                },
              ),
            ),
          ] else if (!widget.wrapInCard)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: () => showAvailableCouponsSheet(context, ref, widget.subtotal, cartShopIds: widget.cartShopIds),
                icon: const Icon(Icons.local_offer_outlined, size: 16),
                label: const Text('View available offers'),
              ),
            ),
        ],
      ],
    );

    if (!widget.wrapInCard) return content;
    return AppCard(padding: const EdgeInsets.all(14), child: content);
  }
}

class _SavingsLine extends StatelessWidget {
  final String label;
  final double amount;
  final bool bold;
  const _SavingsLine({required this.label, required this.amount, this.bold = false});

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              color: Brand.success,
            ),
          ),
        ),
        Text(
          bold ? '₹${amount.round()}' : '− ₹${amount.round()}',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
            color: Brand.success,
          ),
        ),
      ]);
}
