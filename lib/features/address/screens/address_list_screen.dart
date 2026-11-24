import 'package:flutter/material.dart';

import '../../../core/app_config/app_config.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../models/address_model.dart';
import '../providers/address_provider.dart';
import 'address_form_screen.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/brand_widgets.dart';

/// Saved addresses. When [selectable] is true (checkout), tapping returns the
/// chosen [AddressModel] via Navigator.pop.
class AddressListScreen extends ConsumerWidget {
  final bool selectable;
  const AddressListScreen({super.key, this.selectable = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(addressProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: Text(selectable ? 'Select Delivery Address' : 'Saved Addresses',
            style: const TextStyle(color: AppColors.textDark, fontSize: 18)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 2,
        highlightElevation: 4,
        shape: const StadiumBorder(),
        icon: const Icon(Icons.add),
        label: const Text('Add address'),
        onPressed: () async {
          final added = await Navigator.push<bool>(context,
              MaterialPageRoute(builder: (_) => const AddressFormScreen()));
          if (added == true) ref.invalidate(addressProvider);
        },
      ),
      body: async.view(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
        error: (e, _) => ErrorView(error: e, title: "Couldn't load your addresses", onRetry: () => ref.invalidate(addressProvider)),
        data: (list) {
          if (list.isEmpty) return const _EmptyAddresses();
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, i) => _AddressCard(
              address: list[i],
              selectable: selectable,
              onSelect: selectable ? () => Navigator.pop(context, list[i]) : null,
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
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onSelect,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(address.name,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 15)),
                  const SizedBox(width: 8),
                  _tag(address.type),
                  if (address.isDefault) ...[
                    const SizedBox(width: 6),
                    _tag('DEFAULT', color: AppColors.success),
                  ],
                ],
              ),
              if (address.latitude != null && address.longitude != null &&
                  ServiceArea.current?.problem(address.latitude!, address.longitude!, pincode: address.pincode) != null) ...[
                const SizedBox(height: 6),
                Row(children: [
                  const Icon(Icons.location_off_outlined, size: 15, color: Color(0xFFDC2626)),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text('Outside our delivery area: orders to this address can\'t be placed',
                        style: const TextStyle(fontSize: 12, color: Color(0xFFDC2626), fontWeight: FontWeight.w600)),
                  ),
                ]),
              ],
              const SizedBox(height: 6),
              Text(address.shortLine,
                  style: const TextStyle(color: AppColors.textGrey, fontSize: 13, height: 1.4)),
              const SizedBox(height: 4),
              Text('Phone: ${address.phone}',
                  style: const TextStyle(color: AppColors.textGrey, fontSize: 13)),
              const Divider(height: 20),
              Row(
                children: [
                  _action(Icons.edit_outlined, 'Edit', () async {
                    final ok = await Navigator.push<bool>(context,
                        MaterialPageRoute(
                            builder: (_) => AddressFormScreen(existing: address)));
                    if (ok == true) ref.invalidate(addressProvider);
                  }),
                  if (!address.isDefault)
                    _action(Icons.check_circle_outline, 'Set default',
                        () => ref.read(addressProvider.notifier).setDefault(address.id)),
                  _action(Icons.delete_outline, 'Delete',
                      () => _confirmDelete(context, ref), color: AppColors.error),
                  if (selectable) ...[
                    const Spacer(),
                    TextButton(
                      onPressed: onSelect,
                      child: const Text('Deliver here',
                          style: TextStyle(color: AppColors.blue, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete address?'),
        content: const Text('This address will be removed from your account.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(addressProvider.notifier).remove(address.id);
            },
            child: const Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }

  Widget _tag(String t, {Color color = AppColors.dark}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Text(t,
            style: TextStyle(fontSize: 9, color: color, fontWeight: FontWeight.w700)),
      );

  Widget _action(IconData icon, String label, VoidCallback onTap,
          {Color color = AppColors.textGrey}) =>
      InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(right: 16, top: 2, bottom: 2),
          child: Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 4),
              Text(label, style: TextStyle(fontSize: 12, color: color)),
            ],
          ),
        ),
      );
}

class _EmptyAddresses extends StatelessWidget {
  const _EmptyAddresses();
  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.location_off_outlined, size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 12),
            const Text('No saved addresses yet',
                style: TextStyle(color: AppColors.textGrey, fontSize: 15)),
            const SizedBox(height: 4),
            const Text('Add one to check out faster',
                style: TextStyle(color: AppColors.textGrey, fontSize: 13)),
          ],
        ),
      );
}
