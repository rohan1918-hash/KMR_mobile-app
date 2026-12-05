import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/maps/map_markers.dart';
import '../../../core/maps/maps_api.dart';
import '../../../core/network/api_client.dart';

class _Pin {
  final String? label;
  final double lat;
  final double lng;
  const _Pin(this.label, this.lat, this.lng);

  static _Pin? from(dynamic j) {
    if (j is! Map || j['lat'] == null || j['lng'] == null) return null;
    return _Pin(j['label'] as String?, (j['lat'] as num).toDouble(), (j['lng'] as num).toDouble());
  }

  Point get point => pointOf(lat, lng);
}

class _Tracking {
  final String? deliveryState;
  final bool live;
  final _Pin? shop;
  final _Pin? drop;
  final _Pin? rider;
  final String? riderName;
  final String? riderPhone;
  final String? vehicle;
  final DateTime? riderSeenAt;
  final RouteResult? route;
  final int? etaMinutes;

  bool get hasRoadRoute => (route?.path.length ?? 0) > 1;

  const _Tracking({
    this.deliveryState,
    this.live = false,
    this.shop,
    this.drop,
    this.rider,
    this.riderName,
    this.riderPhone,
    this.vehicle,
    this.riderSeenAt,
    this.route,
    this.etaMinutes,
  });

  factory _Tracking.fromJson(Map<String, dynamic> j) {
    final agent = j['agent'] as Map<String, dynamic>?;
    return _Tracking(
      deliveryState: j['deliveryState'] as String?,
      live: j['live'] == true,
      shop: _Pin.from(j['shop']),
      drop: _Pin.from(j['drop']),
      rider: _Pin.from(agent),
      riderName: agent?['label'] as String?,
      riderPhone: agent?['phone'] as String?,
      vehicle: agent?['vehicle'] as String?,
      riderSeenAt: DateTime.tryParse(agent?['updatedAt'] as String? ?? ''),
      route: MapsApi.parseRoute(j['route'] as Map<String, dynamic>?),
      etaMinutes: (j['etaMinutes'] as num?)?.toInt(),
    );
  }
}

/// Live delivery map on the order screen: rider, shop and home pins, the road
/// still to cover and an ETA, refreshed every minute.
class LiveTrackingCard extends StatefulWidget {
  final int orderId;

  /// Called when the rider marks the order delivered, so the screen can refresh.
  final VoidCallback onDelivered;

  const LiveTrackingCard({super.key, required this.orderId, required this.onDelivered});

  @override
  State<LiveTrackingCard> createState() => _LiveTrackingCardState();
}

class _LiveTrackingCardState extends State<LiveTrackingCard> {
  static const _refreshEvery = Duration(minutes: 1);

  MapsConfig? _config;
  _Tracking? _t;
  Timer? _timer;
  bool _loadFailed = false;
  bool _refreshing = false;

  MapboxMap? _map;
  PointAnnotationManager? _pins;
  PolylineAnnotationManager? _lines;
  PointAnnotation? _riderPin;
  bool _staticPinsDrawn = false;
  bool _fitted = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(_refreshEvery, (_) => _refresh());
    _start();
  }

  Future<void> _start() async {
    try {
      final cfg = await MapsApi.ensureReady();
      if (mounted) setState(() => _config = cfg);
    } catch (_) {
      // Map can't be drawn; the status text below still works.
    }
    if (mounted) await _refresh();
  }

  Future<void> _refresh() async {
    if (_refreshing || !mounted) return;
    _refreshing = true;
    try {
      final res = await ApiClient.dio.get('/api/orders/${widget.orderId}/tracking');
      final t = _Tracking.fromJson(res.data as Map<String, dynamic>);
      if (!mounted) return;
      setState(() {
        _t = t;
        _loadFailed = false;
      });
      if (t.deliveryState == 'DELIVERED') {
        _timer?.cancel();
        widget.onDelivered();
        return;
      }
      await _draw();
    } catch (_) {
      if (mounted && _t == null) setState(() => _loadFailed = true);
    } finally {
      _refreshing = false;
    }
  }

  void _onMapCreated(MapboxMap map) {
    _map = map;
    map.scaleBar.updateSettings(ScaleBarSettings(enabled: false));
    map.compass.updateSettings(CompassSettings(enabled: false));
    map.gestures.updateSettings(GesturesSettings(rotateEnabled: false, pitchEnabled: false));
  }

  Future<void> _onStyleLoaded() async {
    final map = _map;
    if (map == null || !mounted) return;
    final lines = await map.annotations.createPolylineAnnotationManager();
    final pins = await map.annotations.createPointAnnotationManager();
    if (!mounted) return;
    _lines = lines;
    _pins = pins;
    _riderPin = null;
    _staticPinsDrawn = false;
    await _draw();
  }

  Future<void> _draw() async {
    final t = _t;
    final pins = _pins;
    final lines = _lines;
    if (t == null || pins == null || lines == null) return;

    if (!_staticPinsDrawn) {
      _staticPinsDrawn = true;
      if (t.shop != null) {
        await pins.create(PointAnnotationOptions(
          geometry: t.shop!.point,
          image: await MapMarkers.icon(Icons.storefront, const Color(0xFFE65100)),
          iconSize: 0.5,
        ));
      }
      if (t.drop != null) {
        await pins.create(PointAnnotationOptions(
          geometry: t.drop!.point,
          image: await MapMarkers.icon(Icons.home_rounded, const Color(0xFF15803D)),
          iconSize: 0.5,
        ));
      }
    }

    if (t.rider != null && t.live) {
      if (_riderPin == null) {
        _riderPin = await pins.create(PointAnnotationOptions(
          geometry: t.rider!.point,
          image: await MapMarkers.icon(Icons.two_wheeler, const Color(0xFF1D4ED8)),
          iconSize: 0.55,
          symbolSortKey: 10,
        ));
      } else {
        _riderPin!.geometry = t.rider!.point;
        await pins.update(_riderPin!);
      }
    } else if (_riderPin case final pin?) {
      _riderPin = null;
      await pins.delete(pin);
    }

    await lines.deleteAll();
    if (t.live && t.rider != null && t.drop != null) {
      await lines.create(PolylineAnnotationOptions(
        geometry: LineString(coordinates: [
          t.rider!.point.coordinates,
          if (t.hasRoadRoute) ...t.route!.path,
          t.drop!.point.coordinates,
        ]),
        lineColor: (t.hasRoadRoute ? const Color(0xFF1D4ED8) : const Color(0xFF64748B)).toARGB32(),
        lineWidth: 5,
        lineOpacity: 0.85,
      ));
    }

    if (!_fitted) {
      _fitted = true;
      _fitAll();
    }
  }

  Future<void> _fitAll() async {
    final t = _t;
    final map = _map;
    if (t == null || map == null) return;
    final pts = [
      if (t.live) t.rider?.point,
      t.shop?.point,
      t.drop?.point,
    ].whereType<Point>().toList();
    if (pts.isEmpty) return;
    if (pts.length == 1) {
      await map.flyTo(CameraOptions(center: pts.first, zoom: 15), MapAnimationOptions(duration: 600));
      return;
    }
    final cam = await map.cameraForCoordinatesPadding(
      pts,
      CameraOptions(),
      MbxEdgeInsets(top: 50, left: 40, bottom: 40, right: 40),
      16,
      null,
    );
    await map.flyTo(cam, MapAnimationOptions(duration: 600));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // ── UI ───────────────────────────────────────────────────────────────────

  String get _headline {
    final t = _t;
    if (t == null) return _loadFailed ? 'Live tracking unavailable' : 'Connecting to your rider…';
    final eta = t.etaMinutes;
    switch (t.deliveryState) {
      case 'ASSIGNED':
        return 'Delivery partner assigned';
      case 'ACCEPTED':
        return eta != null ? 'Picking up your order · arrives in ~$eta min' : 'Rider is picking up your order';
      case 'PICKED_UP':
        return eta != null ? 'On the way · arrives in ~$eta min' : 'Rider is on the way';
      case 'ARRIVED':
        return 'Your rider has arrived';
      default:
        return 'Tracking your order';
    }
  }

  String? get _seenText {
    final seen = _t?.riderSeenAt;
    if (seen == null || _t?.live != true) return null;
    final ago = DateTime.now().difference(seen.toLocal());
    if (ago.inMinutes < 2) return null;
    return 'Rider location updated ${ago.inMinutes} min ago';
  }

  @override
  Widget build(BuildContext context) {
    final t = _t;
    final showMap = _config?.hasToken == true && t != null && (t.drop != null || t.shop != null);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(_headline,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textDark)),
      if (_seenText != null) ...[
        const SizedBox(height: 4),
        Text(_seenText!, style: const TextStyle(fontSize: 12, color: AppColors.textGrey)),
      ],
      const SizedBox(height: 12),
      if (showMap)
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 230,
            child: Stack(children: [
              MapWidget(
                key: ValueKey('tracking-${widget.orderId}'),
                styleUri: _config!.styleUrl,
                // ignore: deprecated_member_use
                cameraOptions: CameraOptions(
                  center: (t.drop ?? t.shop)!.point,
                  zoom: 14,
                ),
                onMapCreated: _onMapCreated,
                onStyleLoadedListener: (_) => _onStyleLoaded(),
              ),
              Positioned(
                right: 8,
                bottom: 8,
                child: Material(
                  color: Colors.white,
                  shape: const CircleBorder(),
                  elevation: 2,
                  child: IconButton(
                    tooltip: 'Show whole route',
                    icon: const Icon(Icons.center_focus_strong, size: 20, color: AppColors.dark),
                    onPressed: _fitAll,
                  ),
                ),
              ),
            ]),
          ),
        ),
      if (showMap && t.live && t.rider != null && t.drop != null && !t.hasRoadRoute)
        const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text('Direct line to your address', style: TextStyle(fontSize: 12, color: AppColors.textGrey)),
        ),
      if (t?.riderName != null) ...[
        const SizedBox(height: 12),
        Row(children: [
          const CircleAvatar(
            radius: 20,
            backgroundColor: Color(0xFFDBEAFE),
            child: Icon(Icons.two_wheeler, color: Color(0xFF1D4ED8), size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t!.riderName!, style: const TextStyle(fontWeight: FontWeight.w700)),
              if (t.vehicle != null && t.vehicle!.isNotEmpty)
                Text(t.vehicle!, style: const TextStyle(fontSize: 12, color: AppColors.textGrey)),
            ]),
          ),
          if (t.riderPhone != null && t.riderPhone!.isNotEmpty)
            OutlinedButton.icon(
              onPressed: () => launchUrl(Uri(scheme: 'tel', path: t.riderPhone)),
              icon: const Icon(Icons.call, size: 18),
              label: const Text('Call'),
            ),
        ]),
      ],
    ]);
  }
}
