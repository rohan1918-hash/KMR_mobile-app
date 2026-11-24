import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/app_config/app_config.dart';
import '../../core/theme/brand.dart';
import '../../core/widgets/brand_widgets.dart';
import '../auth/providers/auth_provider.dart';
import 'providers/address_provider.dart';
import 'screens/address_form_screen.dart';
import 'screens/address_list_screen.dart';

/// Can this signed-in customer shop? Only inside the delivery area
/// (admin → Settings → Delivery area, e.g. 20 km around Bandipora Main Market).
///
/// Open when the chosen delivery address is inside the area, or, without such an
/// address, when the phone's live location is. Otherwise the shop is closed for
/// them: no products, cart or orders, only profile, settings and addresses, where
/// they can add an address inside the area to continue.
enum AreaStatus { open, outside, noLocation }

class AreaAccess {
  final AreaStatus status;
  /// How far the live location is from the centre (when outside).
  final double? distanceKm;
  const AreaAccess(this.status, {this.distanceKm});
  bool get isOpen => status == AreaStatus.open;
  static const open = AreaAccess(AreaStatus.open);
}

final areaAccessProvider = FutureProvider<AreaAccess>((ref) async {
  await ref.watch(appConfigProvider.future); // loads ServiceArea.current
  final area = ServiceArea.current;
  if (area == null || !area.enabled) return AreaAccess.open;

  // Applies after sign-in (guests sign in before they can order anyway).
  final user = await ref.watch(authProvider.future);
  if (user == null) return AreaAccess.open;

  // A delivery address inside the area is enough, wherever the phone is.
  final addresses = await ref.watch(addressProvider.future);
  if (addresses.isNotEmpty) {
    final def = addresses.firstWhere((a) => a.isDefault, orElse: () => addresses.first);
    if (def.latitude != null && def.longitude != null &&
        area.problem(def.latitude!, def.longitude!, pincode: def.pincode) == null) {
      return AreaAccess.open;
    }
  }

  // Otherwise the live location decides.
  final pos = await _livePosition();
  if (pos == null) return const AreaAccess(AreaStatus.noLocation);
  final km = area.distanceKm(pos.latitude, pos.longitude);
  return km <= area.radiusKm ? AreaAccess.open : AreaAccess(AreaStatus.outside, distanceKm: (km * 10).round() / 10);
});

Future<Position?> _livePosition() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return null;
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
    if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) return null;
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 15)),
    );
  } catch (_) {
    try {
      return await Geolocator.getLastKnownPosition();
    } catch (_) {
      return null;
    }
  }
}

/// Shows [child] only to customers inside the delivery area; everyone else sees
/// why, and how to continue (add an address in the area, or allow location).
class AreaGate extends ConsumerWidget {
  final Widget child;
  /// True for full pages (adds an app bar with a back button).
  final bool page;
  const AreaGate({super.key, required this.child, this.page = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(areaAccessProvider);
    return access.when(
      data: (a) => a.isOpen ? child : _blocked(context, ref, a),
      // While checking, keep the screen calm rather than flashing products.
      loading: () => _wrap(context, const Center(child: CircularProgressIndicator())),
      // A failed check never locks anyone out: the server still refuses
      // addresses and orders outside the area.
      error: (_, _) => child,
    );
  }

  Widget _wrap(BuildContext context, Widget body) =>
      page ? Scaffold(appBar: AppBar(), body: body) : Scaffold(body: SafeArea(child: body));

  Widget _blocked(BuildContext context, WidgetRef ref, AreaAccess a) =>
      _wrap(context, OutOfAreaView(access: a, onRetry: () => ref.invalidate(areaAccessProvider)));
}

class OutOfAreaView extends ConsumerWidget {
  final AreaAccess access;
  final VoidCallback onRetry;
  const OutOfAreaView({super.key, required this.access, required this.onRetry});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final area = ServiceArea.current!;
    final noLocation = access.status == AreaStatus.noLocation;
    final title = noLocation ? 'Where should we deliver?' : "We're not in your area yet";
    final message = noLocation
        ? 'Valley Rush delivers only ${area.description}. Allow location access, '
            'or add a delivery address inside this area, to start shopping.'
        : 'Valley Rush delivers only ${area.description}. '
            'You are about ${ServiceArea.formatKm(access.distanceKm ?? 0)} km away, so shopping isn\'t available here. '
            'If you want delivery to an address inside the area, add it below.';

    Future<void> addAddress() async {
      final addresses = ref.read(addressProvider).valueOrNull ?? const [];
      await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => addresses.isEmpty ? const AddressFormScreen() : const AddressListScreen()),
      );
      ref.invalidate(addressProvider);
      onRetry();
    }

    return ListView(padding: const EdgeInsets.fromLTRB(28, 40, 28, 28), children: [
      Center(
        child: Container(
          width: 96,
          height: 96,
          decoration: const BoxDecoration(color: Brand.lavenderTile, shape: BoxShape.circle),
          child: Icon(noLocation ? Icons.location_searching_rounded : Icons.location_off_outlined,
              size: 44, color: Brand.violet),
        ),
      ),
      const SizedBox(height: 22),
      Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 10),
      Text(message,
          textAlign: TextAlign.center, style: const TextStyle(color: Brand.muted, fontSize: 14.5, height: 1.5)),
      const SizedBox(height: 28),
      GradientButton(label: 'Add an address in ${area.name}', onPressed: addAddress),
      const SizedBox(height: 10),
      if (noLocation)
        OutlinedButton.icon(
          onPressed: () async {
            final perm = await Geolocator.checkPermission();
            if (perm == LocationPermission.deniedForever) {
              await Geolocator.openAppSettings();
            } else if (!await Geolocator.isLocationServiceEnabled()) {
              await Geolocator.openLocationSettings();
            }
            onRetry();
          },
          icon: const Icon(Icons.my_location_rounded),
          label: const Text('Use my location'),
        )
      else
        OutlinedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Check my location again'),
        ),
      const SizedBox(height: 18),
      const Text('Your profile, orders, addresses and settings are in the Profile tab.',
          textAlign: TextAlign.center, style: TextStyle(color: Brand.faint, fontSize: 12.5)),
    ]);
  }
}
