import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/constants/app_colors.dart';

class MapPickerResult {
  final double latitude;
  final double longitude;
  final String? addressLine1;
  final String? addressLine2;
  final String? city;
  final String? state;
  final String? pincode;

  const MapPickerResult({
    required this.latitude,
    required this.longitude,
    this.addressLine1,
    this.addressLine2,
    this.city,
    this.state,
    this.pincode,
  });
}

class MapPickerScreen extends StatefulWidget {
  final double? initialLat;
  final double? initialLng;

  const MapPickerScreen({super.key, this.initialLat, this.initialLng});

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  late final MapController _mapController;
  late LatLng _center;
  String _addressText = 'Move the pin to your delivery location';
  bool _loading = false;
  bool _geocoding = false;
  MapPickerResult? _result;
  Timer? _debounce;

  static const _defaultLat = 34.0837;  // Kashmir (user's region)
  static const _defaultLng = 74.7973;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _center = LatLng(
      widget.initialLat ?? _defaultLat,
      widget.initialLng ?? _defaultLng,
    );
    if (widget.initialLat == null) {
      _useCurrentLocation();
    } else {
      _reverseGeocode(_center);
    }
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _loading = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showSnack('Location services are disabled. Enable them in Settings.');
        setState(() => _loading = false);
        return;
      }

      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
        if (perm == LocationPermission.denied) {
          _showSnack('Location permission denied.');
          setState(() => _loading = false);
          return;
        }
      }
      if (perm == LocationPermission.deniedForever) {
        _showSnack('Location permission permanently denied. Enable it in Settings.');
        setState(() => _loading = false);
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      final newCenter = LatLng(pos.latitude, pos.longitude);
      setState(() {
        _center = newCenter;
        _loading = false;
      });
      _mapController.move(newCenter, 16.0);
      _reverseGeocode(newCenter);
    } catch (e) {
      setState(() => _loading = false);
      _showSnack('Could not get location. Place the pin manually.');
    }
  }

  Future<void> _reverseGeocode(LatLng pos) async {
    setState(() => _geocoding = true);
    try {
      final resp = await Dio().get(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {
          'lat': pos.latitude.toString(),
          'lon': pos.longitude.toString(),
          'format': 'json',
          'addressdetails': '1',
          'zoom': '18',
        },
        options: Options(headers: {
          'User-Agent': 'ValleyRush/1.0',
          'Accept-Language': 'en',
        }),
      );

      if (resp.statusCode == 200) {
        final data = resp.data is String ? json.decode(resp.data) : resp.data;
        final addr = data['address'] as Map<String, dynamic>? ?? {};
        final displayName = data['display_name'] as String? ?? '';

        final road = addr['road'] ?? addr['pedestrian'] ?? addr['neighbourhood'] ?? '';
        final houseNumber = addr['house_number'] ?? '';
        final suburb = addr['suburb'] ?? addr['village'] ?? addr['hamlet'] ?? '';
        final city = addr['city'] ?? addr['town'] ?? addr['county'] ?? addr['state_district'] ?? '';
        final state = addr['state'] ?? '';
        final pincode = addr['postcode'] ?? '';

        final line1 = [houseNumber, road].where((s) => s.toString().isNotEmpty).join(', ');
        final line2 = suburb.toString();

        setState(() {
          _addressText = displayName;
          _geocoding = false;
          _result = MapPickerResult(
            latitude: pos.latitude,
            longitude: pos.longitude,
            addressLine1: line1.isNotEmpty ? line1 : null,
            addressLine2: line2.isNotEmpty ? line2 : null,
            city: city.toString().isNotEmpty ? city.toString() : null,
            state: state.toString().isNotEmpty ? state.toString() : null,
            pincode: pincode.toString().isNotEmpty ? pincode.toString() : null,
          );
        });
      }
    } catch (_) {
      setState(() {
        _geocoding = false;
        _result = MapPickerResult(
          latitude: pos.latitude,
          longitude: pos.longitude,
        );
      });
    }
  }

  void _showSnack(String msg) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), duration: const Duration(seconds: 3)),
      );
    }
  }

  void _onMapMoved(MapCamera camera, bool hasGesture) {
    if (hasGesture) {
      setState(() => _center = camera.center);
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 500), () {
        _reverseGeocode(camera.center);
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _center,
              initialZoom: 16.0,
              onPositionChanged: _onMapMoved,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all,
              ),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.valleyrush.marketplace',
              ),
            ],
          ),

          // Center pin (always in the middle of the screen)
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 36),
              child: Icon(
                Icons.location_on,
                size: 48,
                color: AppColors.primary,
                shadows: const [
                  Shadow(color: Colors.black38, blurRadius: 6, offset: Offset(0, 3)),
                ],
              ),
            ),
          ),

          // Pin shadow dot
          const Center(
            child: Padding(
              padding: EdgeInsets.only(top: 12),
              child: Icon(Icons.fiber_manual_record, size: 8, color: Colors.black45),
            ),
          ),

          // Top bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.white,
                      child: IconButton(
                        icon: const Icon(Icons.arrow_back, color: AppColors.dark),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text('Set delivery location',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.dark,
                        )),
                  ],
                ),
              ),
            ),
          ),

          // Use current location button
          Positioned(
            right: 16,
            bottom: 200,
            child: FloatingActionButton.small(
              backgroundColor: Colors.white,
              onPressed: _loading ? null : _useCurrentLocation,
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(Icons.my_location, color: AppColors.primary),
            ),
          ),

          // Bottom address card
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, -2))],
              ),
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.location_on, color: AppColors.primary, size: 20),
                      const SizedBox(width: 8),
                      const Text('Delivery location',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          )),
                      const Spacer(),
                      if (_geocoding)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _addressText,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textGrey,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: (_geocoding || _result == null) ? null : () {
                        Navigator.pop(context, _result);
                      },
                      child: const Text('Confirm location',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
