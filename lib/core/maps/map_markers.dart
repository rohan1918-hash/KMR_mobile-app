import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

/// Round map markers drawn from Material icons (white glyph on a coloured disc),
/// rendered once to PNG and cached for Mapbox point annotations.
class MapMarkers {
  MapMarkers._();

  static final Map<String, Uint8List> _cache = {};

  static Future<Uint8List> icon(IconData icon, Color color, {double size = 96}) async {
    final key = '${icon.codePoint}-${color.toARGB32()}-$size';
    final hit = _cache[key];
    if (hit != null) return hit;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final r = size / 2;
    final centre = Offset(r, r);
    canvas.drawCircle(centre.translate(0, 3), r - 6,
        Paint()..color = Colors.black26..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    canvas.drawCircle(centre, r - 6, Paint()..color = Colors.white);
    canvas.drawCircle(centre, r - 12, Paint()..color = color);

    final tp = TextPainter(textDirection: TextDirection.ltr)
      ..text = TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontSize: size * 0.46,
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          color: Colors.white,
        ),
      )
      ..layout();
    tp.paint(canvas, centre - Offset(tp.width / 2, tp.height / 2));

    final image = await recorder.endRecording().toImage(size.toInt(), size.toInt());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    return _cache[key] = bytes!.buffer.asUint8List();
  }
}

Point pointOf(double lat, double lng) => Point(coordinates: Position(lng, lat));
