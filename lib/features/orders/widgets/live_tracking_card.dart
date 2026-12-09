import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/maps/map_markers.dart';
import '../../../core/maps/maps_api.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/brand.dart';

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

/// Live delivery map on the order screen: rider, shop and home pins, route & ETA.
class LiveTrackingCard extends StatefulWidget {
  final int orderId;
  final VoidCallback onDelivered;

  const LiveTrackingCard({super.key, required this.orderId, required this.onDelivered});

  @override
  State<LiveTrackingCard> createState() => _LiveTrackingCardState();
}

class _LiveTrackingCardState extends State<LiveTrackingCard> {
  static const _refreshEvery = Duration(seconds: 10);

  MapsConfig? _config;
  _Tracking? _t;
  Timer? _timer;
  bool _loadFailed = false;

  MapboxMap? _map;
  PointAnnotationManager? _pins;
  PolylineAnnotationManager? _lines;
  PointAnnotation? _riderPin;
  bool _staticPinsDrawn = false;
  bool _fitted = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      final cfg = await MapsApi.ensureReady();
      if (mounted) setState(() => _config = cfg);
    } catch (_) {}
    await _refresh();
    _timer = Timer.periodic(_refreshEvery, (_) => _refresh());
  }

  Future<void> _refresh() async {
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
      _draw();
    } catch (_) {
      if (mounted && _t == null) setState(() => _loadFailed = true);
    }
  }

  Future<void> _onMapCreated(MapboxMap map) async {
    _map = map;
    map.scaleBar.updateSettings(ScaleBarSettings(enabled: false));
    map.compass.updateSettings(CompassSettings(enabled: false));
    map.gestures.updateSettings(GesturesSettings(rotateEnabled: false, pitchEnabled: false));
    _lines = await map.annotations.createPolylineAnnotationManager();
    _pins = await map.annotations.createPointAnnotationManager();
    _draw();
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
          image: await MapMarkers.icon(Icons.storefront, Brand.saffron),
          iconSize: 0.5,
        ));
      }
      if (t.drop != null) {
        await pins.create(PointAnnotationOptions(
          geometry: t.drop!.point,
          image: await MapMarkers.icon(Icons.home_rounded, Brand.success),
          iconSize: 0.5,
        ));
      }
    }

    if (t.rider != null && t.live) {
      if (_riderPin == null) {
        _riderPin = await pins.create(PointAnnotationOptions(
          geometry: t.rider!.point,
          image: await MapMarkers.icon(Icons.two_wheeler, Brand.obsidian),
          iconSize: 0.55,
          symbolSortKey: 10,
        ));
      } else {
        _riderPin!.geometry = t.rider!.point;
        await pins.update(_riderPin!);
      }
    }

    await lines.deleteAll();
    if (t.route != null && t.route!.path.length > 1) {
      await lines.create(PolylineAnnotationOptions(
        geometry: LineString(coordinates: t.route!.path),
        lineColor: Brand.saffron.toARGB32(),
        lineWidth: 5,
        lineOpacity: 0.88,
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
    final pts = [if (t.live) t.rider?.point, t.shop?.point, t.drop?.point].whereType<Point>().toList();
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
    final c = context.vr;
    final t = _t;
    final showMap = _config?.hasToken == true && t != null && (t.drop != null || t.shop != null);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(_headline, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: c.ink)),
      if (_seenText != null) ...[
        const SizedBox(height: 4),
        Text(_seenText!, style: TextStyle(fontSize: 12, color: c.muted)),
      ],
      const SizedBox(height: 12),
      if (showMap)
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            height: 230,
            child: Stack(children: [
              MapWidget(
                key: ValueKey('tracking-${widget.orderId}'),
                styleUri: _config!.styleUrl,
                // ignore: deprecated_member_use
                cameraOptions: CameraOptions(center: (t.drop ?? t.shop)!.point, zoom: 14),
                onMapCreated: _onMapCreated,
              ),
              Positioned(
                right: 10,
                bottom: 10,
                child: Material(
                  color: c.card,
                  shape: CircleBorder(side: BorderSide(color: c.line)),
                  elevation: 2,
                  child: IconButton(
                    tooltip: 'Show whole route',
                    icon: Icon(Icons.center_focus_strong, size: 20, color: c.ink),
                    onPressed: _fitAll,
                  ),
                ),
              ),
            ]),
          ),
        ),
      if (t?.riderName != null) ...[
        const SizedBox(height: 12),
        Row(children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: c.accentTile,
            child: Icon(Icons.two_wheeler_rounded, color: c.accentDeep, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t!.riderName!, style: TextStyle(fontWeight: FontWeight.w700, color: c.ink)),
              if (t.vehicle != null && t.vehicle!.isNotEmpty) Text(t.vehicle!, style: TextStyle(fontSize: 12, color: c.muted)),
            ]),
          ),
          if (t.riderPhone != null && t.riderPhone!.isNotEmpty)
            OutlinedButton.icon(
              onPressed: () => launchUrl(Uri(scheme: 'tel', path: t.riderPhone)),
              icon: const Icon(Icons.call_rounded, size: 17),
              label: const Text('Call'),
            ),
        ]),
      ],
    ]);
  }
}
