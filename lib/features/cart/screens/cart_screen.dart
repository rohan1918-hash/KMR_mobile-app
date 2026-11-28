import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/theme/brand.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../models/cart_model.dart';
import '../providers/cart_provider.dart';
import '../../checkout/screens/checkout_screen.dart';
import '../../home/screens/home_screen.dart';
import '../../../core/widgets/async_view.dart';

final _rupee = NumberFormat('#,##,##0', 'en_IN');

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartAsync = ref.watch(cartProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: cartAsync.view(
          loading: () => const Text('Cart'),
          error: (_, _) => const Text('Cart'),
          data: (cart) => Text(
            cart.totalItems == 0
                ? 'Cart'
                : 'Cart (${cart.totalItems} ${cart.totalItems == 1 ? "item" : "items"})',
            style: const TextStyle(fontSize: 17),
          ),
        ),
        actions: [
          if ((cartAsync.valueOrNull?.totalItems ?? 0) > 0)
            TextButton(
              onPressed: () => _confirmClear(context, ref),
              child: const Text('Clear',
                  style: TextStyle(color: AppColors.textGrey, fontSize: 13)),
            ),
        ],
      ),
      body: cartAsync.view(
        loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primary)),
        error: (e, _) => ErrorView(error: e, title: "Couldn't load your cart", onRetry: () => ref.invalidate(cartProvider)),
        data: (all) {
          if (all.items.isEmpty) return const _EmptyCart();
          // Each restaurant is ordered on its own (all shops together): show one at a time.
          final orderGroup = selectedCartGroup(all, ref.watch(cartGroupKeyProvider));
          final cart = all.only(orderGroup);

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => ref.read(cartProvider.notifier).refresh(),
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.only(top: 8, bottom: 8),
                    children: [
                      if (orderGroup != null) _GroupChooser(groups: all.groups, selected: orderGroup),
                      if (cart.closedShops.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                          child: NoticeBox(
                            text: '${cart.closedShops.join(', ')} ${cart.closedShops.length == 1 ? 'is' : 'are'} closed right now. '
                                'Remove ${cart.closedShops.length == 1 ? 'its' : 'their'} items to check out, or try again later.',
                            icon: Icons.storefront_outlined,
                            fg: Brand.warning,
                            bg: Brand.warningBg,
                          ),
                        ),
                      // One block per shop: each shop packs and ships separately.
                      for (final group in _groupByShop(cart)) ...[
                        _ShopHeader(name: group.name, delivery: group.delivery, open: group.open),
                        for (final item in group.items)
                          _CartItemCard(
                            item: item,
                            restaurant: group.delivery?.restaurant == true,
                            onUpdateQty: (qty) => ref.read(cartProvider.notifier).updateQuantity(item.cartItemId, qty),
                            onRemove: () => ref.read(cartProvider.notifier).removeItem(item.cartItemId),
                          ),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ),
                ),
                _PriceBreakdown(cart: cart, orderingFrom: orderGroup?.name),
              ],
            ),
          );
        },
      ),
    );
  }

  void _confirmClear(BuildContext context, WidgetRef ref) {
    showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Clear Cart'),
        content: const Text('Remove all items from your cart?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              ref.read(cartProvider.notifier).clearCart();
              Navigator.pop(context);
            },
            child: const Text('Clear',
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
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
  const _ShopHeader({required this.name, required this.open, required this.delivery});

  @override
  Widget build(BuildContext context) {
    final d = delivery;
    final parts = <String>[
      if (d != null) d.deliveryCharge == 0 ? 'Free delivery' : 'Delivery ₹${_rupee.format(d.deliveryCharge.round())}',
      if (d?.distanceKm != null) '${d!.distanceKm!.toStringAsFixed(1)} km',
      if (d != null) 'packs in ~${d.prepMinutes} min',
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
      child: Row(children: [
        Icon(Icons.storefront_rounded, size: 18, color: open ? Brand.violet : Brand.muted),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
            if (parts.isNotEmpty) Text(parts.join(' · '), style: const TextStyle(fontSize: 12, color: Brand.muted)),
          ]),
        ),
        if (!open) const StatusPill(label: 'Closed', fg: Brand.danger, bg: Brand.dangerBg),
      ]),
    );
  }
}

// ── Cart item card ────────────────────────────────────────────────────────────

/// "Order from": the restaurants (each its own order) and the shops in the cart.
class _GroupChooser extends ConsumerWidget {
  final List<CartGroup> groups;
  final CartGroup selected;
  const _GroupChooser({required this.groups, required this.selected});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('ORDER FROM',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.textGrey, letterSpacing: .5)),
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
          const Text('Each restaurant is a separate order. The rest stays in your cart for your next order.',
              style: TextStyle(fontSize: 12, color: AppColors.textGrey, height: 1.35)),
        ]),
      );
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
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Product image
                GestureDetector(
                  onTap: () =>
                      context.push('/product/${item.productId}'),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: item.productImageUrl != null
                        ? CachedNetworkImage(
                            imageUrl: item.productImageUrl!,
                            width: 90,
                            height: 90,
                            fit: BoxFit.cover,
                            placeholder: (_, _) => Container(
                                width: 90,
                                height: 90,
                                color: AppColors.fill),
                            errorWidget: (_, _, _) => _ImgPlaceholder(),
                          )
                        : _ImgPlaceholder(),
                  ),
                ),
                const SizedBox(width: 12),

                // Product info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (item.brandName != null)
                        Text(item.brandName!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.textGrey,
                                fontWeight: FontWeight.w500)),
                      Text(
                        item.productName,
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textDark,
                            height: 1.3),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text('Sold by ${item.shopName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textGrey)),
                      const SizedBox(height: 6),
                      // Price row
                      Row(
                        children: [
                          Text(
                            '₹${_rupee.format(item.sellingPrice.round())}',
                            style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textDark),
                          ),
                          const SizedBox(width: 8),
                          if (item.discountPercent > 0)
                            Flexible(
                              child: Text(
                                '₹${_rupee.format(item.mrp.round())}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textGrey,
                                    decoration: TextDecoration.lineThrough,
                                    decorationColor: AppColors.textGrey),
                              ),
                            ),
                        ],
                      ),
                      if (item.discountPercent > 0)
                        Text(
                          '${item.discountPercent}% off',
                          style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.success,
                              fontWeight: FontWeight.w500),
                        ),
                    ],
                  ),
                ),

                // Removing is done from the quantity stepper (bin at 1), so
                // there is one clear way to remove an item.
              ],
            ),
          ),

          // Quantity selector + item total
          Container(
            decoration: const BoxDecoration(
              border: Border(
                  top: BorderSide(color: AppColors.border)),
            ),
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                const Text('Qty:',
                    style: TextStyle(
                        fontSize: 12, color: AppColors.textGrey)),
                const SizedBox(width: 10),
                _QtySelector(
                  quantity: item.quantity,
                  max: item.maxQuantity,
                  onChanged: onUpdateQty,
                ),
                const Spacer(),
                Text(
                  '₹${_rupee.format(item.itemTotal.round())}',
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark),
                ),
              ],
            ),
          ),
          // Restaurants: a note for the kitchen ("less spicy"); the seller and rider see it.
          if (restaurant)
            InkWell(
              onTap: () => _editNote(context, ref),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.border))),
                child: Row(children: [
                  Icon(item.note == null ? Icons.edit_note_rounded : Icons.sticky_note_2_rounded,
                      size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item.note ?? 'Add a note for the restaurant (e.g. less spicy)',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: item.note == null ? FontWeight.w500 : FontWeight.w700,
                          color: item.note == null ? AppColors.primary : AppColors.textDark),
                    ),
                  ),
                  if (item.note != null) const Text('Edit', style: TextStyle(fontSize: 12, color: AppColors.primary)),
                ]),
              ),
            ),
        ],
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

class _ImgPlaceholder extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        width: 90,
        height: 90,
        color: AppColors.fill,
        child: const Icon(Icons.image_outlined,
            color: AppColors.textGrey, size: 32),
      );
}

// ── Quantity selector ─────────────────────────────────────────────────────────

class _QtySelector extends StatelessWidget {
  final int quantity;
  final int max;
  final ValueChanged<int> onChanged;

  const _QtySelector({
    required this.quantity,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _QtyBtn(
            icon: quantity == 1 ? Icons.delete_outline : Icons.remove,
            color: quantity == 1 ? AppColors.error : AppColors.textGrey,
            onPressed: () => onChanged(quantity - 1),
          ),
          Container(
            width: 36,
            alignment: Alignment.center,
            child: Text('$quantity',
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w600)),
          ),
          _QtyBtn(
            icon: Icons.add,
            color: quantity >= max ? Colors.grey : AppColors.textDark,
            onPressed: quantity >= max ? null : () => onChanged(quantity + 1),
          ),
        ],
      ),
    );
  }
}

class _QtyBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback? onPressed;

  const _QtyBtn({
    required this.icon,
    required this.color,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: 16, color: color),
        ),
      );
}

// ── Price breakdown ───────────────────────────────────────────────────────────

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
  /// When the cart has more than one order in it: the one being checked out.
  final String? orderingFrom;
  const _PriceBreakdown({required this.cart, this.orderingFrom});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(
          16, 14, 16, MediaQuery.paddingOf(context).bottom + 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Summary title
          const Row(
            children: [
              Text('PRICE DETAILS',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textGrey,
                      letterSpacing: 0.5)),
            ],
          ),
          const SizedBox(height: 10),
          // Rows add up to the total: price (MRP) − discount + delivery.
          // Promo codes are applied at checkout.
          _PriceRow(
              label: 'Price (${cart.totalItems} ${cart.totalItems == 1 ? 'item' : 'items'})',
              value: '₹${_rupee.format((cart.subtotal + cart.totalSavings).round())}'),
          if (cart.totalSavings > 0)
            _PriceRow(
              label: 'Discount',
              value: '− ₹${_rupee.format(cart.totalSavings.round())}',
              valueColor: AppColors.success,
            ),
          _PriceRow(
            label: 'Delivery fee',
            value: cart.deliveryCharge == 0
                ? 'FREE'
                : '₹${_rupee.format(cart.deliveryCharge.round())}',
            valueColor: cart.deliveryCharge == 0 ? AppColors.success : null,
          ),
          if (cart.packingCharges > 0)
            _PriceRow(label: 'Packing charges', value: '₹${_rupee.format(cart.packingCharges.round())}'),
          if (cart.foodGst > 0)
            _PriceRow(label: 'GST on food', value: '₹${_rupee.format(cart.foodGst.round())}'),
          const Divider(height: 14),
          _PriceRow(
            label: 'Total Amount',
            value: '₹${_rupee.format(cart.totalAmount.round())}',
            bold: true,
            fontSize: 16,
          ),
          if (cart.totalSavings > 0) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'You will save ₹${_rupee.format(cart.totalSavings.round())} on this order',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.success,
                    fontWeight: FontWeight.w600),
              ),
            ),
          ],
          const SizedBox(height: 14),
          GradientButton(
            label: cart.closedShops.isNotEmpty
                ? 'Remove items from closed shops'
                : orderingFrom != null
                    ? 'Order from $orderingFrom · ₹${_rupee.format(cart.totalAmount.round())}'
                    : 'Proceed to checkout · ₹${_rupee.format(cart.totalAmount.round())}',
            onPressed: cart.closedShops.isEmpty
                ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CheckoutScreen()))
                : null,
          ),
        ],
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

  const _PriceRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.bold = false,
    this.fontSize = 13,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Expanded(
              child: Text(label,
                  style: TextStyle(
                      fontSize: fontSize,
                      color: bold ? AppColors.textDark : AppColors.textGrey,
                      fontWeight:
                          bold ? FontWeight.w700 : FontWeight.normal)),
            ),
            Text(value,
                style: TextStyle(
                    fontSize: fontSize,
                    fontWeight:
                        bold ? FontWeight.w700 : FontWeight.w500,
                    color: valueColor ??
                        (bold ? AppColors.textDark : AppColors.textDark))),
          ],
        ),
      );
}

// ── Empty cart ────────────────────────────────────────────────────────────────

class _EmptyCart extends ConsumerWidget {
  const _EmptyCart();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.shopping_cart_outlined,
                  size: 80, color: Colors.grey.shade300),
              const SizedBox(height: 16),
              const Text('Your cart is empty',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark)),
              const SizedBox(height: 8),
              const Text('Add products to your cart\nto get started',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textGrey)),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => goShopping(context, ref),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.dark,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 32, vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6)),
                ),
                child: const Text('Shop Now',
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      );
}
