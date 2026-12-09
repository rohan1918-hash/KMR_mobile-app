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

enum AreaStatus { open, outside, noLocation }

class AreaAccess {
  final AreaStatus status;
  final double? distanceKm;
  final String? place;
  const AreaAccess(this.status, {this.distanceKm, this.place});
  bool get isOpen => status == AreaStatus.open;
  static const open = AreaAccess(AreaStatus.open);
}

final areaAccessProvider = FutureProvider<AreaAccess>((ref) async {
  await ref.watch(appConfigProvider.selectAsync((_) => _areaKey(ServiceArea.current)));
  final area = ServiceArea.current;
  if (area == null || !area.enabled) return AreaAccess.open;

  final signedInAs = await ref.watch(authProvider.selectAsync((u) => u?.email));
  if (signedInAs == null) return AreaAccess.open;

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

  final pos = await _livePosition();
  if (pos == null) return AreaAccess(AreaStatus.noLocation, place: addressPlace);
  final km = area.distanceKm(pos.latitude, pos.longitude);
  if (km <= area.radiusKm) return AreaAccess.open;
  String? place;
  try {
    final p = await MapsApi.reverse(pos.latitude, pos.longitude);
    place = [p.city ?? p.line2, p.state].whereType<String>().where((s) => s.isNotEmpty).join(', ');
  } catch (_) {}
  return AreaAccess(
    AreaStatus.outside,
    distanceKm: (km * 10).round() / 10,
    place: (place == null || place.isEmpty) ? 'Your current location' : place,
  );
});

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
    return ref.watch(areaAccessProvider).when(
          skipLoadingOnReload: true,
          data: (a) => a.isOpen ? child : NotServiceableScreen(access: a),
          loading: () => const _CheckingScreen(),
          error: (_, _) => child,
        );
  }
}

class _CheckingScreen extends StatelessWidget {
  const _CheckingScreen();

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Scaffold(
      backgroundColor: c.page,
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          CircularProgressIndicator(color: c.accent),
          const SizedBox(height: 16),
          Text('Checking delivery at your location…', style: TextStyle(color: c.muted)),
        ]),
      ),
    );
  }
}

class NotServiceableScreen extends ConsumerWidget {
  final AreaAccess access;
  const NotServiceableScreen({super.key, required this.access});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.vr;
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
      backgroundColor: c.page,
      body: SafeArea(
        child: Column(children: [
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
                      Icon(Icons.location_on_rounded, color: c.accent, size: 22),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Delivering to', style: TextStyle(fontSize: 11.5, color: c.muted)),
                          Row(children: [
                            Flexible(
                              child: Text(
                                access.place ?? (noLocation ? 'Location not set' : 'Your current location'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.ink),
                              ),
                            ),
                            Icon(Icons.keyboard_arrow_down_rounded, color: c.ink),
                          ]),
                        ]),
                      ),
                    ]),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Profile',
                icon: Icon(Icons.account_circle_outlined, size: 28, color: c.ink),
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
                  decoration: BoxDecoration(
                    color: c.accentTile,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: c.isDark ? Colors.white.withValues(alpha: 0.14) : Colors.white.withValues(alpha: 0.85),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (c.isDark ? Colors.black : Brand.ink).withValues(alpha: c.isDark ? 0.30 : 0.08),
                        blurRadius: 16,
                        offset: const Offset(0, 7),
                      ),
                    ],
                  ),
                  child: Icon(noLocation ? Icons.location_searching_rounded : Icons.storefront_outlined, size: 64, color: c.accent),
                ),
                const SizedBox(height: 28),
                Text(
                  noLocation ? 'Where should we deliver?' : "Sorry, we're not here yet!",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: c.ink),
                ),
                const SizedBox(height: 10),
                Text(
                  noLocation
                      ? 'Allow location access, or choose a delivery address, so we can show shops near you.'
                      : 'We deliver only ${area.description}. '
                          'Your location is about ${ServiceArea.formatKm(access.distanceKm ?? 0)} km away. '
                          "We're working to reach more areas soon.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: c.muted, fontSize: 14.5, height: 1.5),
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
