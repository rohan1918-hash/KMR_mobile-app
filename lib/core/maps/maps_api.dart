import 'package:dio/dio.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import '../network/api_client.dart';

/// Map settings served by the backend (/api/maps/config), so the Mapbox key
/// lives in the server's .env and can be rotated without an app release.
class MapsConfig {
  final String accessToken;
  final String styleUrl;
  final double defaultLat;
  final double defaultLng;

  const MapsConfig({
    required this.accessToken,
    required this.styleUrl,
    required this.defaultLat,
    required this.defaultLng,
  });

  bool get hasToken => accessToken.isNotEmpty;

  Point get defaultCenter => Point(coordinates: Position(defaultLng, defaultLat));
}

/// An address resolved from a map pin or a search result.
class PlaceResult {
  final double lat;
  final double lng;
  final String? fullAddress;
  final String? name;
  final String? line1;
  final String? line2;
  final String? city;
  final String? state;
  final String? pincode;

  const PlaceResult({
    required this.lat,
    required this.lng,
    this.fullAddress,
    this.name,
    this.line1,
    this.line2,
    this.city,
    this.state,
    this.pincode,
  });

  factory PlaceResult.fromJson(Map<String, dynamic> j) => PlaceResult(
        lat: (j['lat'] as num).toDouble(),
        lng: (j['lng'] as num).toDouble(),
        fullAddress: j['fullAddress'] as String?,
        name: j['name'] as String?,
        line1: j['line1'] as String?,
        line2: j['line2'] as String?,
        city: j['city'] as String?,
        state: j['state'] as String?,
        pincode: j['pincode'] as String?,
      );

  /// Short second line for search suggestions: "Bandipora, Jammu and Kashmir".
  String get subtitle => [line2, city, state]
      .whereType<String>()
      .where((s) => s.isNotEmpty && s != name)
      .toSet()
      .join(', ');
}

class RouteResult {
  final double distanceMeters;
  final double durationSeconds;
  final List<Position> path;

  const RouteResult(this.distanceMeters, this.durationSeconds, this.path);

  String get distanceText => distanceMeters >= 1000
      ? '${(distanceMeters / 1000).toStringAsFixed(1)} km'
      : '${distanceMeters.round()} m';

  String get durationText {
    final min = (durationSeconds / 60).ceil();
    return min < 60 ? '$min min' : '${min ~/ 60} h ${min % 60} min';
  }
}

/// Backend maps endpoints. Address lookup, search and routes run on the server,
/// so the app only ever holds the public drawing token.
class MapsApi {
  MapsApi._();

  static MapsConfig? _config;
  static Future<MapsConfig>? _loading;

  /// Loads the map config once and hands the token to the Mapbox SDK.
  static Future<MapsConfig> ensureReady() {
    if (_config != null) return Future.value(_config);
    return _loading ??= _load();
  }

  static Future<MapsConfig> _load() async {
    try {
      final res = await ApiClient.dio.get('/api/maps/config');
      final j = res.data as Map<String, dynamic>;
      final cfg = MapsConfig(
        accessToken: j['accessToken'] as String? ?? '',
        styleUrl: j['styleUrl'] as String? ?? MapboxStyles.MAPBOX_STREETS,
        defaultLat: (j['defaultLat'] as num?)?.toDouble() ?? 34.42008,
        defaultLng: (j['defaultLng'] as num?)?.toDouble() ?? 74.638792,
      );
      if (cfg.hasToken) MapboxOptions.setAccessToken(cfg.accessToken);
      _config = cfg;
      return cfg;
    } finally {
      // Let a failed load (offline, signed out) be retried next time.
      _loading = null;
    }
  }

  /// Street address for a point. Gives up after 6 s: the pin is what counts,
  /// and the customer can type the address details themselves.
  static Future<PlaceResult> reverse(double lat, double lng) async {
    final res = await ApiClient.dio.get('/api/maps/reverse',
        queryParameters: {'lat': lat, 'lng': lng},
        options: Options(receiveTimeout: const Duration(seconds: 6), sendTimeout: const Duration(seconds: 6)));
    return PlaceResult.fromJson(res.data as Map<String, dynamic>);
  }

  static Future<List<PlaceResult>> search(String q, {double? lat, double? lng}) async {
    final res = await ApiClient.dio.get('/api/maps/search', queryParameters: {
      'q': q,
      'lat': ?lat,
      'lng': ?lng,
    });
    return (res.data as List)
        .map((e) => PlaceResult.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Road route through [stops] given as (lat, lng); null if none was found.
  static Future<RouteResult?> route(List<(double, double)> stops) async {
    final points = stops.map((s) => '${s.$1},${s.$2}').join(';');
    final res =
        await ApiClient.dio.get('/api/maps/route', queryParameters: {'points': points});
    return parseRoute(res.data as Map<String, dynamic>?);
  }

  static RouteResult? parseRoute(Map<String, dynamic>? j) {
    if (j == null || j['path'] == null) return null;
    if (j.containsKey('available') && j['available'] != true) return null;
    final path = (j['path'] as List)
        .map((p) => Position((p[1] as num).toDouble(), (p[0] as num).toDouble()))
        .toList();
    return RouteResult(
      (j['distanceMeters'] as num).toDouble(),
      (j['durationSeconds'] as num).toDouble(),
      path,
    );
  }
}
