import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/app_config/app_config.dart';
import '../../core/maps/maps_api.dart';
import '../../core/theme/brand.dart';
import '../../core/widgets/brand_widgets.dart';
import '../auth/providers/auth_provider.dart';
import '../profile/screens/profile_screen.dart';
import 'providers/address_provider.dart';
import 'screens/address_form_screen.dart';
import 'screens/address_list_screen.dart';

/// Is the signed-in customer inside the delivery area (admin → Settings →
/// Delivery area, e.g. 20 km around Bandipora Main Market)?
///
/// Yes when their delivery address is inside it, or, without such an address,
/// when the phone's live location is. If not, the app shows one "We're not here
/// yet" screen (like quick-commerce apps do) instead of shops and products.
enum AreaStatus { open, outside, noLocation }

class AreaAccess {
  final AreaStatus status;
  final double? distanceKm; // from the centre, when outside
  final String? place;      // "Sopore, Jammu and Kashmir", for the header
  const AreaAccess(this.status, {this.distanceKm, this.place});
  bool get isOpen => status == AreaStatus.open;
  static const open = AreaAccess(AreaStatus.open);
}

/// Checked once, then again only when something that decides the answer
/// changes: the delivery area, who is signed in, or the delivery address. The
/// app reloads its settings and session every time it comes back to the front;
/// that alone doesn't repeat the check (or the location lookup).
final areaAccessProvider = FutureProvider<AreaAccess>((ref) async {
  // Loading the config sets ServiceArea.current.
  await ref.watch(appConfigProvider.selectAsync((_) => _areaKey(ServiceArea.current)));
  final area = ServiceArea.current;
  if (area == null || !area.enabled) return AreaAccess.open;

  final signedInAs = await ref.watch(authProvider.selectAsync((u) => u?.email));
  if (signedInAs == null) return AreaAccess.open; // guests sign in before ordering

  // A delivery address inside the area is enough, wherever the phone is.
  final def = await ref.watch(addressProvider.selectAsync((addresses) {
    if (addresses.isEmpty) return null;
    final d = addresses.firstWhere((a) => a.isDefault, orElse: () => addresses.first);
    return (lat: d.latitude, lng: d.longitude, pincode: d.pincode, place: d.shortLine);
  }));
  String? addressPlace;
  if (def != null && def.lat != null && def.lng != null) {
    if (area.problem(def.lat!, def.lng!, pincode: def.pincode) == null) return AreaAccess.open;
    addressPlace = def.place;
  }

  // Otherwise the live location decides.
  final pos = await _livePosition();
  if (pos == null) return AreaAccess(AreaStatus.noLocation, place: addressPlace);
  final km = area.distanceKm(pos.latitude, pos.longitude);
  if (km <= area.radiusKm) return AreaAccess.open;
  String? place;
  try {
    final p = await MapsApi.reverse(pos.latitude, pos.longitude);
    place = [p.city ?? p.line2, p.state].whereType<String>().where((s) => s.isNotEmpty).join(', ');
  } catch (_) {/* the distance is enough */}
  return AreaAccess(AreaStatus.outside,
      distanceKm: (km * 10).round() / 10, place: (place == null || place.isEmpty) ? 'Your current location' : place);
});

/// What about the delivery area decides the check (not its wording).
String? _areaKey(ServiceArea? a) =>
    a == null ? null : '${a.enabled}|${a.centerLat}|${a.centerLng}|${a.radiusKm}|${a.pincodes.join(',')}';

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

/// Shows [child] inside the delivery area; elsewhere the "not here yet" screen.
class AreaGate extends ConsumerWidget {
  final Widget child;
  const AreaGate({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Only the very first check shows the "Checking…" screen; later re-checks
    // keep the app on screen until the answer changes.
    return ref.watch(areaAccessProvider).when(
          skipLoadingOnReload: true,
          data: (a) => a.isOpen ? child : NotServiceableScreen(access: a),
          loading: () => const _CheckingScreen(),
          // A failed check never locks anyone out: the server still refuses
          // addresses and orders outside the area.
          error: (_, _) => child,
        );
  }
}

class _CheckingScreen extends StatelessWidget {
  const _CheckingScreen();

  @override
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            CircularProgressIndicator(color: Brand.violet),
            SizedBox(height: 16),
            Text('Checking delivery at your location…', style: TextStyle(color: Brand.muted)),
          ]),
        ),
      );
}

/// "We're not here yet": the whole app for customers outside the delivery area.
/// The location at the top and the main button both let them change it.
class NotServiceableScreen extends ConsumerWidget {
  final AreaAccess access;
  const NotServiceableScreen({super.key, required this.access});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final area = ServiceArea.current!;
    final noLocation = access.status == AreaStatus.noLocation;

    void recheck() => ref.invalidate(areaAccessProvider);

    Future<void> changeLocation() async {
      final addresses = ref.read(addressProvider).valueOrNull ?? const [];
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => addresses.isEmpty ? const AddressFormScreen() : const AddressListScreen()),
      );
      ref.invalidate(addressProvider);
      recheck();
    }

    Future<void> allowLocation() async {
      final perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.deniedForever) {
        await Geolocator.openAppSettings();
      } else if (!await Geolocator.isLocationServiceEnabled()) {
        await Geolocator.openLocationSettings();
      }
      recheck();
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(children: [
          // Location header, as on the home screen.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 8, 0),
            child: Row(children: [
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: changeLocation,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(children: [
                      const Icon(Icons.location_on_rounded, color: Brand.violet, size: 22),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Text('Delivering to', style: TextStyle(fontSize: 11.5, color: Brand.muted)),
                          Row(children: [
                            Flexible(
                              child: Text(access.place ?? (noLocation ? 'Location not set' : 'Your current location'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Brand.ink)),
                            ),
                            const Icon(Icons.keyboard_arrow_down_rounded, color: Brand.ink),
                          ]),
                        ]),
                      ),
                    ]),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Profile',
                icon: const Icon(Icons.account_circle_outlined, size: 28, color: Brand.ink),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
              ),
            ]),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Container(
                  width: 150,
                  height: 150,
                  decoration: const BoxDecoration(color: Brand.lavenderTile, shape: BoxShape.circle),
                  child: Icon(noLocation ? Icons.location_searching_rounded : Icons.storefront_outlined,
                      size: 70, color: Brand.violet),
                ),
                const SizedBox(height: 28),
                Text(noLocation ? 'Where should we deliver?' : "Sorry, we're not here yet!",
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Brand.ink)),
                const SizedBox(height: 10),
                Text(
                  noLocation
                      ? 'Allow location access, or choose a delivery address, so we can show shops near you.'
                      : 'We deliver only ${area.description}. '
                          'Your location is about ${ServiceArea.formatKm(access.distanceKm ?? 0)} km away. '
                          "We're working to reach more areas soon.",
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Brand.muted, fontSize: 14.5, height: 1.5),
                ),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(children: [
              if (noLocation) ...[
                GradientButton(label: 'Allow location access', onPressed: allowLocation),
                const SizedBox(height: 8),
                TextButton(onPressed: changeLocation, child: const Text('Enter a delivery address')),
              ] else ...[
                GradientButton(label: 'Change location', onPressed: changeLocation),
                const SizedBox(height: 8),
                TextButton(onPressed: recheck, child: const Text('Try again')),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}
