import 'dart:async';

/// Broadcast when the server says the session is over (expired, signed out
/// elsewhere, password changed, account blocked). The app listens once at the
/// top level, clears the session and returns to the login screen.
class SessionEvents {
  SessionEvents._();

  static final _controller = StreamController<String>.broadcast();
  static Stream<String> get stream => _controller.stream;

  static DateTime? _last;

  /// [message] is shown on the login screen. Repeated calls within a few
  /// seconds (several requests failing together) are collapsed into one.
  static void ended(String message) {
    final now = DateTime.now();
    if (_last != null && now.difference(_last!) < const Duration(seconds: 5)) return;
    _last = now;
    _controller.add(message);
  }
}
