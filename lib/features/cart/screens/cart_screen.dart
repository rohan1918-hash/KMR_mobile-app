import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/network/api_error.dart';
import '../../../core/theme/brand.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_modals.dart';
import '../../../core/widgets/vr_responsive.dart';
import '../../../core/widgets/vr_skeletons.dart';
import '../../checkout/models/coupon_models.dart';
import '../../checkout/providers/coupon_provider.dart';
import '../../checkout/screens/checkout_screen.dart';
import '../../checkout/widgets/coupon_widgets.dart';
import '../../home/screens/home_screen.dart';
import '../models/cart_model.dart';
import '../providers/cart_provider.dart';

final _rupee = NumberFormat('#,##,##0', 'en_IN');

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.vr;
    final cartAsync = ref.watch(cartProvider);

    return Scaffold(
      backgroundColor: c.page,
      appBar: AppBar(
        title: cartAsync.view(
          loading: () => const Text('Cart'),
          error: (_, _) => const Text('Cart'),
          data: (cart) => Text(
            cart.totalItems == 0 ? 'Cart' : 'Cart (${cart.totalItems} ${cart.totalItems == 1 ? 'item' : 'items'})',
          ),
        ),
        actions: [
          if ((cartAsync.valueOrNull?.totalItems ?? 0) > 0)
            TextButton(
              onPressed: () => _confirmClear(context, ref),
              child: Text('Clear', style: TextStyle(color: c.muted, fontSize: 13)),
            ),
        ],
      ),
      body: cartAsync.view(
        loading: () => const VrListSkeleton(count: 4, itemHeight: 136),
        error: (e, _) => ErrorView(error: e, title: "Couldn't load your cart", onRetry: () => ref.invalidate(cartProvider)),
        data: (all) {
          if (all.items.isEmpty) return const _EmptyCart();
          final orderGroup = selectedCartGroup(all, ref.watch(cartGroupKeyProvider));
          final cart = all.only(orderGroup);
          ref.read(appliedCouponProvider.notifier).syncForSubtotal(cart.subtotal);
          final couponState = ref.watch(appliedCouponProvider);
          final coupon = couponState.activeResult;
          final cartShopIds = <int>{for (final i in cart.items) ?i.shopId};

          return RefreshIndicator(
            color: c.accent,
            onRefresh: () => ref.read(cartProvider.notifier).refresh(),
            child: Column(
              children: [
                Expanded(
                  child: VrConstrained(
                    maxWidth: 760,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      children: [
                        if (orderGroup != null) _GroupChooser(groups: all.groups, selected: orderGroup),
                        if (cart.closedShops.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: NoticeBox(
                              text: '${cart.closedShops.join(', ')} ${cart.closedShops.length == 1 ? 'is' : 'are'} closed right now. '
                                  'Remove ${cart.closedShops.length == 1 ? 'its' : 'their'} items to check out, or try again later.',
                              icon: Icons.storefront_outlined,
                              fg: Brand.warning,
                              bg: c.warningBg,
                            ),
                          ),
                        for (final group in _groupByShop(cart)) ...[
                          _ShopHeader(
                            name: group.name,
                            delivery: group.delivery,
                            open: group.open,
                            freeDeliveryOffer: coupon?.freeDelivery == true,
                          ),
                          for (final item in group.items)
                            _CartItemCard(
                              item: item,
                              restaurant: group.delivery?.restaurant == true,
                              onUpdateQty: (qty) => _runCartAction(
                                context,
                                () => ref.read(cartProvider.notifier).updateQuantity(item.cartItemId, qty),
                              ),
                              onRemove: () => _runCartAction(
                                context,
                                () => ref.read(cartProvider.notifier).removeItem(item.cartItemId),
                              ),
                            ),
                          const SizedBox(height: 10),
                        ],
                        DiscountAndCouponCard(
                          subtotal: cart.subtotal,
                          itemSavings: cart.totalSavings,
                          cartShopIds: cartShopIds,
                          showSavingsSummary: true,
                          wrapInCard: true,
                        ),
                      ],
                    ),
                  ),
                ),
                if (MediaQuery.viewInsetsOf(context).bottom < 80)
                  _PriceBreakdown(cart: cart, orderingFrom: orderGroup?.name, coupon: coupon),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _runCartAction(BuildContext context, Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (context.mounted) showSnack(context, apiMessage(e), error: true);
    }
  }

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final ok = await showVrConfirmDialog(
      context: context,
      title: 'Clear Cart',
      message: 'Remove all items from your cart?',
      confirmLabel: 'Clear',
      destructive: true,
    );
    if (ok && context.mounted) {
      await _runCartAction(context, () => ref.read(cartProvider.notifier).clearCart());
    }
  }
}

class _ShopGroup {
  final String name;
  final bool open;
  final ShopDelivery? delivery;
  final List<CartItemModel> items;
  _ShopGroup(this.name, this.open, this.delivery, this.items);
}

List<_ShopGroup> _groupByShop(CartData cart) {
  final groups = <String, _ShopGroup>{};
  for (final item in cart.items) {
    final key = item.shopId?.toString() ?? item.shopName;
    final delivery = cart.deliveries.where((d) => d.shopId == item.shopId).firstOrNull;
    groups.putIfAbsent(key, () => _ShopGroup(item.shopName, delivery?.open ?? item.shopOpen, delivery, [])).items.add(item);
  }
  return groups.values.toList();
}

class _ShopHeader extends StatelessWidget {
  final String name;
  final bool open;
  final ShopDelivery? delivery;
  final bool freeDeliveryOffer;
  const _ShopHeader({required this.name, required this.open, required this.delivery, this.freeDeliveryOffer = false});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final d = delivery;
    final deliveryLabel = d == null
        ? null
        : d.deliveryCharge == 0
            ? (freeDeliveryOffer ? 'Free delivery' : 'Delivery ₹0')
            : 'Delivery ₹${_rupee.format(d.deliveryCharge.round())}';
    final parts = <String>[
      if (deliveryLabel != null) deliveryLabel,
      if (d?.distanceKm != null) '${d!.distanceKm!.toStringAsFixed(1)} km',
      if (d != null) 'packs in ~${d.prepMinutes} min',
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 8),
      child: Row(children: [
        Icon(Icons.storefront_rounded, size: 18, color: open ? c.actionAccent : c.muted),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: c.ink)),
            if (parts.isNotEmpty) Text(parts.join(' · '), style: TextStyle(fontSize: 12, color: c.muted)),
          ]),
        ),
        if (!open) StatusPill(label: 'Closed', fg: Brand.danger, bg: c.dangerBg),
      ]),
    );
  }
}

/// "Order from": the restaurants (each its own order) and the shops in the cart.
class _GroupChooser extends ConsumerWidget {
  final List<CartGroup> groups;
  final CartGroup selected;
  const _GroupChooser({required this.groups, required this.selected});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.vr;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('ORDER FROM',
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: c.muted, letterSpacing: 0.6)),
        const SizedBox(height: 6),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: groups.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final g = groups[i];
              return ChoiceChip(
                avatar: Icon(g.restaurant ? Icons.restaurant_rounded : Icons.storefront_rounded, size: 16),
                label: Text('${g.name} · ${g.itemCount}'),
                selected: g.key == selected.key,
                onSelected: (_) => ref.read(cartGroupKeyProvider.notifier).state = g.key,
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        Text('Each restaurant is a separate order. The rest stays in your cart for your next order.',
            style: TextStyle(fontSize: 12, color: c.muted, height: 1.35)),
      ]),
    );
  }
}

class _CartItemCard extends ConsumerWidget {
  final CartItemModel item;
  final bool restaurant;
  final ValueChanged<int> onUpdateQty;
  final VoidCallback onRemove;

  const _CartItemCard({
    required this.item,
    this.restaurant = false,
    required this.onUpdateQty,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.vr;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    onTap: () => context.push('/product/${item.productId}'),
                    child: VrImage(
                      url: item.productImageUrl,
                      width: 88,
                      height: 88,
                      fit: BoxFit.contain,
                      radius: 14,
                      padding: const EdgeInsets.all(8),
                      studioWell: true,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (item.brandName != null)
                          Text(item.brandName!, maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 10.5, color: c.muted, fontWeight: FontWeight.w600)),
                        Text(item.productName, maxLines: 2, overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: c.ink, height: 1.3)),
                        if (item.variantName != null && item.variantName!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: c.accentSoft,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: c.accentLine),
                            ),
                            child: Text('Size: ${item.variantName}',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.accentDeep)),
                          ),
                        ],
                        const SizedBox(height: 4),
                        Text('Sold by ${item.shopName}', maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11.5, color: c.muted)),
                        const SizedBox(height: 6),
                        Row(children: [
                          Text('₹${_rupee.format(item.sellingPrice.round())}',
                              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: c.ink)),
                          const SizedBox(width: 8),
                          if (item.discountPercent > 0)
                            Flexible(
                              child: Text('₹${_rupee.format(item.mrp.round())}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 11.5, color: c.faint, decoration: TextDecoration.lineThrough)),
                            ),
                        ]),
                        if (item.discountPercent > 0)
                          Text('${item.discountPercent}% off', style: const TextStyle(fontSize: 11, color: Brand.success, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(children: [
                Text('Qty', style: TextStyle(fontSize: 12.5, color: c.muted, fontWeight: FontWeight.w500)),
                const SizedBox(width: 10),
                _QtySelector(quantity: item.quantity, max: item.maxQuantity, onChanged: onUpdateQty),
                const Spacer(),
                Text('₹${_rupee.format(item.itemTotal.round())}',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.ink)),
              ]),
            ),
            if (restaurant)
              InkWell(
                onTap: () => _editNote(context, ref),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(14, 9, 14, 10),
                  decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
                  child: Row(children: [
                    Icon(item.note == null ? Icons.edit_note_rounded : Icons.sticky_note_2_rounded,
                        size: 18, color: c.actionAccent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item.note ?? 'Add a note for the restaurant (e.g. less spicy)',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: item.note == null ? FontWeight.w500 : FontWeight.w700,
                          color: item.note == null ? c.actionAccent : c.ink,
                        ),
                      ),
                    ),
                    if (item.note != null) Text('Edit', style: TextStyle(fontSize: 12, color: c.actionAccent, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _editNote(BuildContext context, WidgetRef ref) async {
    final note = await showDialog<String>(
      context: context,
      builder: (_) => _NoteDialog(title: 'Note for ${item.productName}', initial: item.note),
    );
    if (note == null) return;
    final error = await ref.read(cartProvider.notifier).setNote(item.cartItemId, note);
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    }
  }
}

class _QtySelector extends StatelessWidget {
  final int quantity;
  final int max;
  final ValueChanged<int> onChanged;

  const _QtySelector({required this.quantity, required this.max, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Container(
      decoration: BoxDecoration(
        color: c.accentTile,
        border: Border.all(color: c.line.withValues(alpha: 0.85), width: 0.85),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        _QtyBtn(
          icon: quantity == 1 ? Icons.delete_outline_rounded : Icons.remove_rounded,
          color: quantity == 1 ? Brand.danger : c.inkSoft,
          onPressed: () => onChanged(quantity - 1),
        ),
        Container(
          width: 30,
          alignment: Alignment.center,
          child: Text('$quantity', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: c.ink)),
        ),
        _QtyBtn(
          icon: Icons.add_rounded,
          color: quantity >= max ? c.faint : c.ink,
          onPressed: quantity >= max ? null : () => onChanged(quantity + 1),
        ),
      ]),
    );
  }
}

class _QtyBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback? onPressed;
  const _QtyBtn({required this.icon, required this.color, this.onPressed});

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onPressed,
        child: Padding(padding: const EdgeInsets.all(7), child: Icon(icon, size: 17, color: color)),
      );
}

/// Owns its text field, so it lives until the dialog has fully closed.
class _NoteDialog extends StatefulWidget {
  final String title;
  final String? initial;
  const _NoteDialog({required this.title, this.initial});
  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  late final _ctrl = TextEditingController(text: widget.initial ?? '');

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.title),
        content: TextField(
          controller: _ctrl,
          autofocus: true,
          maxLength: 200,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'e.g. less spicy, no onion'),
        ),
        actions: [
          if (widget.initial != null) TextButton(onPressed: () => Navigator.pop(context, ''), child: const Text('Remove note')),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, _ctrl.text.trim()), child: const Text('Save')),
        ],
      );
}

class _PriceBreakdown extends StatelessWidget {
  final CartData cart;
  final String? orderingFrom;
  final CouponResult? coupon;
  const _PriceBreakdown({required this.cart, this.orderingFrom, this.coupon});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final couponDiscount = (coupon != null && coupon!.valid) ? coupon!.discount : 0.0;
    final totalPayable = (cart.totalAmount - couponDiscount).clamp(0, double.infinity).toDouble();
    final totalSaved = cart.totalSavings + couponDiscount;

    return Padding(
      padding: EdgeInsets.fromLTRB(12, 4, 12, bottomInset > 0 ? bottomInset + 6 : 12),
      child: VrConstrained(
        maxWidth: 760,
        child: LiquidGlassSurface(
          radius: 24,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Text('PRICE DETAILS', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: c.muted, letterSpacing: 0.8)),
          ]),
          const SizedBox(height: 10),
          _PriceRow(
            label: 'Price (${cart.totalItems} ${cart.totalItems == 1 ? 'item' : 'items'})',
            value: '₹${_rupee.format((cart.subtotal + cart.totalSavings).round())}',
          ),
          if (cart.totalSavings > 0)
            _PriceRow(
              label: 'Discount',
              value: '− ₹${_rupee.format(cart.totalSavings.round())}',
              valueColor: Brand.success,
            ),
          if (couponDiscount > 0 && coupon != null)
            _PriceRow(
              label: 'Coupon (${coupon!.code})',
              value: '− ₹${_rupee.format(couponDiscount.round())}',
              valueColor: Brand.success,
            ),
          if (cart.foodGst > 0)
            _PriceRow(label: 'GST', value: '₹${_rupee.format(cart.foodGst.round())}'),
          if (cart.packingCharges > 0)
            _PriceRow(label: 'Packaging charges', value: '₹${_rupee.format(cart.packingCharges.round())}'),
          _PriceRow(
            label: 'Delivery fee',
            value: (cart.deliveryCharge == 0 && coupon?.freeDelivery == true)
                ? 'FREE'
                : '₹${_rupee.format(cart.deliveryCharge.round())}',
            valueColor: (cart.deliveryCharge == 0 && coupon?.freeDelivery == true) ? Brand.success : null,
          ),
          const Divider(height: 16),
          _PriceRow(
            label: 'Total Amount',
            value: '₹${_rupee.format(totalPayable.round())}',
            bold: true,
            fontSize: 16.5,
          ),
          if (totalSaved > 0) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(color: c.successBg, borderRadius: BorderRadius.circular(10)),
              child: Text(
                'You will save ₹${_rupee.format(totalSaved.round())} on this order',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: Brand.success, fontWeight: FontWeight.w600),
              ),
            ),
          ],
          const SizedBox(height: 14),
          GradientButton(
            label: cart.closedShops.isNotEmpty
                ? 'Remove items from closed shops'
                : orderingFrom != null
                    ? 'Order from $orderingFrom · ₹${_rupee.format(totalPayable.round())}'
                    : 'Proceed to checkout · ₹${_rupee.format(totalPayable.round())}',
            trailingIcon: cart.closedShops.isEmpty ? Icons.arrow_forward_rounded : null,
            onPressed: cart.closedShops.isEmpty
                ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CheckoutScreen()))
                : null,
          ),
        ]),
        ),
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool bold;
  final double fontSize;
  const _PriceRow({required this.label, required this.value, this.valueColor, this.bold = false, this.fontSize = 13.5});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        Expanded(
          child: Text(label, style: TextStyle(fontSize: fontSize, color: bold ? c.ink : c.muted, fontWeight: bold ? FontWeight.w700 : FontWeight.w400)),
        ),
        Text(value, style: TextStyle(fontSize: fontSize, fontWeight: bold ? FontWeight.w700 : FontWeight.w500, color: valueColor ?? c.ink)),
      ]),
    );
  }
}

class _EmptyCart extends ConsumerWidget {
  const _EmptyCart();

  @override
  Widget build(BuildContext context, WidgetRef ref) => EmptyState(
        icon: Icons.shopping_cart_outlined,
        title: 'Your cart is empty',
        message: 'Add products to your cart to get started.',
        actionLabel: 'Shop Now',
        onAction: () => goShopping(context, ref),
      );
}
