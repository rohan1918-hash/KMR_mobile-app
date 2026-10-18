import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kmr_marketplace/core/network/api_client.dart';

void main() {
  test('device label is always a valid HTTP header value', () {
    expect(asciiHeader('Pixel 8 · Android 15 · v1.0.0 (1)'), 'Pixel 8 Android 15 v1.0.0 (1)');
    expect(asciiHeader('Redmi Note 13 Pro+ | Android 14'), 'Redmi Note 13 Pro+ | Android 14');
    expect(asciiHeader('小米 14 | Android 15'), '14 | Android 15');
    expect(asciiHeader('x' * 300).length, 120);
    // Dart's HTTP client refuses non-ASCII header values before sending.
    final h = Headers()..set('X-Device', asciiHeader('Pixel – 8 · Android'));
    expect(h.value('X-Device'), 'Pixel 8 Android');
  });
}
