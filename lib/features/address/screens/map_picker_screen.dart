import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart' as geo;
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import '../../../core/app_config/app_config.dart';
import '../../../core/maps/map_markers.dart';
import '../../../core/maps/maps_api.dart';
import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';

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

/// Full-screen Mapbox picker styled in Obsidian & Golden Saffron.
class MapPickerScreen extends StatefulWidget {
  final double? initialLat;
  final double? initialLng;
  const MapPickerScreen({super.key, this.initialLat, this.initialLng});

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  MapsConfig? _config;
  String? _configError;
  MapboxMap? _map;

  double? _lat;
  double? _lng;
  PlaceResult? _place;
  bool _moving = false;
  bool _resolving = false;
  bool _locating = false;
  int _lookupSeq = 0;
  Timer? _idleDebounce;

  bool _searching = false;
  final _searchCtrl = TextEditingController();
  Timer? _searchDebounce;
  List<PlaceResult> _results = [];
  bool _searchLoading = false;

  @override
  void initState() {
    super.initState();
    _lat = widget.initialLat;
    _lng = widget.initialLng;
    _loadConfig();
  }

  Future<void> _loadConfig() async {
    setState(() => _configError = null);
    try {
      final cfg = await MapsApi.ensureReady();
      if (!cfg.hasToken) {
        setState(() => _configError = 'Maps are not set up on the server yet.');
        return;
      }
      _lat ??= cfg.defaultLat;
      _lng ??= cfg.defaultLng;
      setState(() => _config = cfg);
      if (widget.initialLat == null) _useCurrentLocation(silent: true);
    } catch (_) {
      setState(() => _configError = 'Could not load the map. Check your connection and try again.');
    }
  }

  void _onMapCreated(MapboxMap map) {
    _map = map;
    map.gestures.updateSettings(GesturesSettings(rotateEnabled: false, pitchEnabled: false));
    map.scaleBar.updateSettings(ScaleBarSettings(enabled: false));
    map.compass.updateSettings(CompassSettings(enabled: false));
    _enableLocationPuck();
    _drawServiceArea(map);
  }

  Future<void> _drawServiceArea(MapboxMap map) async {
    final area = ServiceArea.current;
    if (area == null || !area.enabled) return;
    try {
      final lines = await map.annotations.createPolylineAnnotationManager();
      const steps = 96;
      final dLat = area.radiusKm / 111.195;
      final dLng = dLat / math.cos(area.centerLat * math.pi / 180);
      final ring = [
        for (var i = 0; i <= steps; i++)
          Position(area.centerLng + dLng * math.cos(2 * math.pi * i / steps), area.centerLat + dLat * math.sin(2 * math.pi * i / steps)),
      ];
      await lines.create(PolylineAnnotationOptions(
        geometry: LineString(coordinates: ring),
        lineColor: Brand.saffron.toARGB32(),
        lineWidth: 2.5,
        lineOpacity: 0.85,
      ));
    } catch (_) {}
  }

  String? get _areaProblem {
    final area = ServiceArea.current;
    if (area == null || _lat == null || _lng == null) return null;
    return area.problem(_lat!, _lng!, pincode: _place?.pincode);
  }

  Future<void> _enableLocationPuck() async {
    final perm = await geo.Geolocator.checkPermission();
    if (perm == geo.LocationPermission.always || perm == geo.LocationPermission.whileInUse) {
      await _map?.location.updateSettings(LocationComponentSettings(enabled: true, pulsingEnabled: false));
    }
  }

  void _onCameraChange(CameraChangedEventData _) {
    if (!_moving) setState(() => _moving = true);
    _settle(const Duration(milliseconds: 400));
  }

  void _onMapIdle(MapIdleEventData _) => _settle(const Duration(milliseconds: 100));

  void _settle(Duration after) {
    _idleDebounce?.cancel();
    _idleDebounce = Timer(after, () async {
      final state = await _map?.getCameraState();
      if (state == null || !mounted) return;
      final coords = state.center.coordinates;
      final lat = coords.lat.toDouble();
      final lng = coords.lng.toDouble();
      if (!_moving && _lat == lat && _lng == lng) return;
      setState(() {
        _moving = false;
        _lat = lat;
        _lng = lng;
      });
      _lookup(_lat!, _lng!);
    });
  }

  Future<void> _lookup(double lat, double lng) async {
    final seq = ++_lookupSeq;
    setState(() => _resolving = true);
    try {
      final place = await MapsApi.reverse(lat, lng);
      if (!mounted || seq != _lookupSeq) return;
      setState(() {
        _place = place;
        _resolving = false;
      });
    } catch (_) {
      if (!mounted || seq != _lookupSeq) return;
      setState(() {
        _place = PlaceResult(lat: lat, lng: lng);
        _resolving = false;
      });
    }
  }

  Future<void> _flyTo(double lat, double lng, {double zoom = 17}) async {
    await _map?.flyTo(CameraOptions(center: pointOf(lat, lng), zoom: zoom), MapAnimationOptions(duration: 900));
  }

  Future<void> _useCurrentLocation({bool silent = false}) async {
    setState(() => _locating = true);
    try {
      if (!await geo.Geolocator.isLocationServiceEnabled()) {
        if (!silent && mounted) showSnack(context, 'Turn on location services to use your current location.', error: true);
        return;
      }
      var perm = await geo.Geolocator.checkPermission();
      if (perm == geo.LocationPermission.denied) perm = await geo.Geolocator.requestPermission();
      if (perm == geo.LocationPermission.denied || perm == geo.LocationPermission.deniedForever) {
        if (!silent && mounted) {
          showSnack(
            context,
            perm == geo.LocationPermission.deniedForever
                ? 'Location access is off for Valley Rush. Allow it in Settings.'
                : 'Location access denied. Move the map to place the pin instead.',
            error: true,
          );
        }
        return;
      }
      _enableLocationPuck();
      final pos = await geo.Geolocator.getCurrentPosition(
        locationSettings: const geo.LocationSettings(accuracy: geo.LocationAccuracy.high, timeLimit: Duration(seconds: 10)),
      );
      await _flyTo(pos.latitude, pos.longitude);
    } catch (_) {
      if (!silent && mounted) showSnack(context, 'Could not find your location. Move the map to place the pin.', error: true);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _onSearchChanged(String q) {
    _searchDebounce?.cancel();
    if (q.trim().length < 2) {
      setState(() {
        _results = [];
        _searchLoading = false;
      });
      return;
    }
    setState(() => _searchLoading = true);
    _searchDebounce = Timer(const Duration(milliseconds: 350), () async {
      try {
        final r = await MapsApi.search(q, lat: _lat, lng: _lng);
        if (!mounted || _searchCtrl.text != q) return;
        setState(() {
          _results = r;
          _searchLoading = false;
        });
      } catch (_) {
        if (mounted) setState(() => _searchLoading = false);
      }
    });
  }

  void _closeSearch() {
    FocusScope.of(context).unfocus();
    setState(() {
      _searching = false;
      _results = [];
      _searchCtrl.clear();
    });
  }

  void _pickResult(PlaceResult p) {
    _closeSearch();
    setState(() => _place = p);
    _flyTo(p.lat, p.lng);
  }

  void _confirm() {
    final p = _place;
    if (_lat == null || _lng == null) return;
    Navigator.pop(
      context,
      MapPickerResult(
        latitude: _lat!,
        longitude: _lng!,
        addressLine1: p?.line1 ?? p?.name,
        addressLine2: p?.line2,
        city: p?.city,
        state: p?.state,
        pincode: p?.pincode,
      ),
    );
  }

  @override
  void dispose() {
    _idleDebounce?.cancel();
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cfg = _config;
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: cfg == null
          ? _loadingOrError()
          : Stack(children: [
              MapWidget(
                key: const ValueKey('address-picker-map'),
                styleUri: cfg.styleUrl,
                // ignore: deprecated_member_use
                cameraOptions: CameraOptions(center: pointOf(_lat!, _lng!), zoom: 16.5),
                onMapCreated: _onMapCreated,
                onCameraChangeListener: _onCameraChange,
                onMapIdleListener: _onMapIdle,
              ),
              _centrePin(),
              _topBar(),
              Positioned(right: 16, bottom: 236, child: _locateButton()),
              Positioned(left: 0, right: 0, bottom: 0, child: _addressSheet()),
              if (_searching) _searchOverlay(),
            ]),
    );
  }

  Widget _loadingOrError() {
    final c = context.vr;
    return SafeArea(
      child: Column(children: [
        Align(alignment: Alignment.centerLeft, child: IconButton(icon: Icon(Icons.arrow_back, color: c.ink), onPressed: () => Navigator.pop(context))),
        Expanded(
          child: _configError == null
              ? Center(child: CircularProgressIndicator(color: c.accent))
              : EmptyState(icon: Icons.map_outlined, title: 'Map unavailable', message: _configError!, actionLabel: 'Try again', onAction: _loadConfig, isError: true),
        ),
      ]),
    );
  }

  Widget _centrePin() => IgnorePointer(
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            AnimatedSlide(
              duration: const Duration(milliseconds: 150),
              offset: _moving ? const Offset(0, -0.25) : Offset.zero,
              child: const Icon(Icons.location_on, size: 52, color: Brand.saffron, shadows: [Shadow(color: Colors.black38, blurRadius: 8, offset: Offset(0, 4))]),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: _moving ? 14 : 8,
              height: _moving ? 5 : 4,
              decoration: BoxDecoration(color: Colors.black.withValues(alpha: _moving ? 0.25 : 0.45), borderRadius: BorderRadius.circular(4)),
            ),
            const SizedBox(height: 52),
          ]),
        ),
      );

  Widget _topBar() {
    final c = context.vr;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Row(children: [
            Material(
              color: c.card,
              shape: CircleBorder(side: BorderSide(color: c.line)),
              elevation: 2,
              child: IconButton(icon: Icon(Icons.arrow_back_rounded, color: c.ink), onPressed: () => Navigator.pop(context)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Material(
                color: c.card,
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: c.line)),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() => _searching = true),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                    child: Row(children: [
                      Icon(Icons.search_rounded, color: c.accentDeep, size: 20),
                      const SizedBox(width: 10),
                      Expanded(child: Text('Search area, street or landmark', style: TextStyle(color: c.muted, fontSize: 14))),
                    ]),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _locateButton() {
    final c = context.vr;
    return FloatingActionButton.small(
      heroTag: 'locate',
      backgroundColor: c.card,
      onPressed: _locating ? null : () => _useCurrentLocation(),
      child: _locating
          ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: c.accent))
          : Icon(Icons.my_location_rounded, color: c.accentDeep),
    );
  }

  Widget _addressSheet() {
    final c = context.vr;
    final p = _place;
    final busy = _moving || _resolving;
    final outside = _moving ? null : _areaProblem;
    final canConfirm = !_moving && _lat != null && _lng != null && outside == null;
    final title = p?.line1 ?? p?.name ?? p?.line2 ?? (busy ? 'Finding address…' : 'Pinned location');
    final detail = p?.fullAddress ?? (busy ? 'Hold on while we look up this spot' : 'No street address found here — add details on the next screen');

    return Container(
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: c.line)),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 16, offset: Offset(0, -4))],
      ),
      padding: EdgeInsets.fromLTRB(20, 18, 20, 20 + MediaQuery.of(context).padding.bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('DELIVER TO', style: TextStyle(fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w700, color: c.muted)),
        const SizedBox(height: 8),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(top: 2), child: Icon(Icons.location_on_rounded, color: c.accent, size: 22)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.ink)),
              const SizedBox(height: 4),
              Text(detail, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: c.muted, height: 1.4)),
            ]),
          ),
          if (busy)
            Padding(
              padding: const EdgeInsets.only(left: 8, top: 4),
              child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: c.accent)),
            ),
        ]),
        if (outside != null) ...[
          const SizedBox(height: 14),
          NoticeBox(text: outside, icon: Icons.location_off_outlined, fg: Brand.danger, bg: c.dangerBg),
        ] else if (ServiceArea.current?.enabled == true) ...[
          const SizedBox(height: 10),
          Text(ServiceArea.current!.promise, style: TextStyle(fontSize: 12, color: c.muted)),
        ],
        const SizedBox(height: 16),
        GradientButton(
          label: outside != null ? 'Outside our delivery area' : 'Confirm location',
          onPressed: canConfirm ? _confirm : null,
        ),
      ]),
    );
  }

  Widget _searchOverlay() {
    final c = context.vr;
    return Positioned.fill(
      child: Material(
        color: c.page,
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 12, 8),
              child: Row(children: [
                IconButton(icon: Icon(Icons.arrow_back_rounded, color: c.ink), onPressed: _closeSearch),
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    autofocus: true,
                    textInputAction: TextInputAction.search,
                    onChanged: _onSearchChanged,
                    decoration: InputDecoration(
                      hintText: 'Search area, street or landmark',
                      suffixIcon: _searchCtrl.text.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close, size: 20),
                              onPressed: () {
                                _searchCtrl.clear();
                                _onSearchChanged('');
                              },
                            ),
                    ),
                  ),
                ),
              ]),
            ),
            ListTile(
              leading: Icon(Icons.my_location_rounded, color: c.accentDeep),
              title: Text('Use my current location', style: TextStyle(fontWeight: FontWeight.w600, color: c.accentDeep)),
              onTap: () {
                _closeSearch();
                _useCurrentLocation();
              },
            ),
            const Divider(height: 1),
            if (_searchLoading) LinearProgressIndicator(minHeight: 2, color: c.accent),
            Expanded(
              child: _results.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        _searchCtrl.text.trim().length < 2
                            ? 'Type at least 2 letters, e.g. "Lal Chowk" or "Rajbagh".'
                            : (_searchLoading ? '' : 'No matches. Try a nearby landmark or area name.'),
                        style: TextStyle(color: c.muted),
                      ),
                    )
                  : ListView.separated(
                      itemCount: _results.length,
                      separatorBuilder: (_, _) => const Divider(height: 1, indent: 56),
                      itemBuilder: (_, i) {
                        final r = _results[i];
                        return ListTile(
                          leading: Icon(Icons.location_on_outlined, color: c.muted),
                          title: Text(r.name ?? r.fullAddress ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text(r.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
                          onTap: () => _pickResult(r),
                        );
                      },
                    ),
            ),
          ]),
        ),
      ),
    );
  }
}
