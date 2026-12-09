import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_config/app_config.dart';
import '../../../core/theme/brand.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_modals.dart';
import '../../../core/widgets/vr_responsive.dart';
import '../../../core/widgets/vr_skeletons.dart';
import '../models/address_model.dart';
import '../providers/address_provider.dart';
import 'address_form_screen.dart';

/// Saved addresses. When [selectable] is true (checkout), tapping returns the chosen [AddressModel].
class AddressListScreen extends ConsumerWidget {
  final bool selectable;
  const AddressListScreen({super.key, this.selectable = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.vr;
    final async = ref.watch(addressProvider);

    return Scaffold(
      backgroundColor: c.page,
      appBar: AppBar(title: Text(selectable ? 'Select Delivery Address' : 'Saved Addresses')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: c.accent,
        foregroundColor: c.onAccent,
        elevation: 2,
        highlightElevation: 4,
        shape: const StadiumBorder(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add address', style: TextStyle(fontWeight: FontWeight.w600)),
        onPressed: () async {
          final added = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const AddressFormScreen()));
          if (added == true) ref.invalidate(addressProvider);
        },
      ),
      body: async.view(
        loading: () => const VrListSkeleton(count: 4, itemHeight: 132),
        error: (e, _) => ErrorView(error: e, title: "Couldn't load your addresses", onRetry: () => ref.invalidate(addressProvider)),
        data: (list) {
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.location_off_outlined,
              title: 'No saved addresses yet',
              message: 'Add a delivery address to check out faster.',
            );
          }
          return VrConstrained(
            maxWidth: 760,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 96),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _AddressCard(
                address: list[i],
                selectable: selectable,
                onSelect: selectable ? () => Navigator.pop(context, list[i]) : null,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AddressCard extends ConsumerWidget {
  final AddressModel address;
  final bool selectable;
  final VoidCallback? onSelect;
  const _AddressCard({required this.address, required this.selectable, this.onSelect});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.vr;
    final outside = address.latitude != null &&
        address.longitude != null &&
        ServiceArea.current?.problem(address.latitude!, address.longitude!, pincode: address.pincode) != null;
    return AppCard(
      padding: const EdgeInsets.all(16),
      onTap: onSelect,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Flexible(child: Text(address.name, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: c.ink))),
            const SizedBox(width: 8),
            StatusPill(label: address.type, fg: c.accentDeep, bg: c.accentTile),
            if (address.isDefault) ...[
              const SizedBox(width: 6),
              StatusPill(label: 'DEFAULT', fg: Brand.success, bg: c.successBg),
            ],
          ]),
          if (outside) ...[
            const SizedBox(height: 8),
            Row(children: const [
              Icon(Icons.location_off_outlined, size: 15, color: Brand.danger),
              SizedBox(width: 5),
              Expanded(
                child: Text("Outside our delivery area: orders to this address can't be placed",
                    style: TextStyle(fontSize: 12, color: Brand.danger, fontWeight: FontWeight.w600)),
              ),
            ]),
          ],
          const SizedBox(height: 8),
          Text(address.shortLine, style: TextStyle(color: c.inkSoft, fontSize: 13.5, height: 1.45)),
          const SizedBox(height: 4),
          Text('Phone: ${address.phone}', style: TextStyle(color: c.muted, fontSize: 13)),
          const Divider(height: 22),
          Row(children: [
            _action(context, Icons.edit_outlined, 'Edit', () async {
              final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => AddressFormScreen(existing: address)));
              if (ok == true) ref.invalidate(addressProvider);
            }),
            if (!address.isDefault)
              _action(context, Icons.check_circle_outline_rounded, 'Set default',
                  () => ref.read(addressProvider.notifier).setDefault(address.id)),
            _action(context, Icons.delete_outline_rounded, 'Delete', () => _confirmDelete(context, ref), color: Brand.danger),
            if (selectable) ...[
              const Spacer(),
              TextButton(
                onPressed: onSelect,
                child: Text('Deliver here', style: TextStyle(color: c.accentDeep, fontWeight: FontWeight.w700)),
              ),
            ],
          ]),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final ok = await showVrConfirmDialog(
      context: context,
      title: 'Delete address?',
      message: 'This address will be removed from your account.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (ok) ref.read(addressProvider.notifier).remove(address.id);
  }

  Widget _action(BuildContext context, IconData icon, String label, VoidCallback onTap, {Color? color}) {
    final fg = color ?? context.vr.muted;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(right: 16, top: 4, bottom: 4),
        child: Row(children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: fg)),
        ]),
      ),
    );
  }
}
