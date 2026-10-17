import 'package:dio/dio.dart';

/// A sentence the user can act on, for any error thrown by an API call.
///
/// Never shows raw exceptions ("DioException [bad response]: 403…"): server
/// errors use the server's own message (always written for people), network
/// problems get an offline/timeout message, and 5xx errors carry a short
/// reference so support can find the request in the logs.
String apiMessage(Object? e, [String fallback = 'Something went wrong. Please try again.']) {
  if (e is String && e.isNotEmpty) return e;
  if (e is DioException) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'The connection is slow right now. Please try again.';
      case DioExceptionType.connectionError:
        return "You're offline. Check your internet connection and try again.";
      case DioExceptionType.cancel:
        return 'Request cancelled.';
      default:
        break;
    }
    final res = e.response;
    final data = res?.data;
    final status = res?.statusCode ?? 0;
    final body = data is Map ? data : null;
    final message = body?['message']?.toString();
    final ref = body?['requestId'] != null ? ' (ref ${body!['requestId']})' : '';
    if (status >= 500) {
      if (status == 502 || status == 503 || status == 504) {
        return (message ?? "We're updating the service. Please try again in a minute.") + ref;
      }
      return (message ?? 'Something went wrong on our side. Please try again.') + ref;
    }
    if (message != null && message.isNotEmpty) return message;
    switch (status) {
      case 401:
        return 'Please sign in again.';
      case 403:
        return "You don't have access to this.";
      case 404:
        return "We couldn't find that. It may have been removed.";
      case 413:
        return 'That file is too large. Please choose a smaller one.';
      case 429:
        return 'Too many attempts. Please wait a moment and try again.';
    }
    return fallback;
  }
  return fallback;
}

/// The server's machine-readable error code (e.g. SESSION_EXPIRED), if any.
String? apiCode(Object? e) {
  if (e is DioException && e.response?.data is Map) {
    return (e.response!.data as Map)['code']?.toString();
  }
  return null;
}

/// Per-field validation messages from a 400 VALIDATION_FAILED response.
Map<String, String> apiFieldErrors(Object? e) {
  if (e is DioException && e.response?.data is Map) {
    final errs = (e.response!.data as Map)['errors'];
    if (errs is Map) return errs.map((k, v) => MapEntry(k.toString(), v.toString()));
  }
  return const {};
}

/// True when the failure is "no internet / slow network" rather than a real error.
bool isOffline(Object? e) =>
    e is DioException &&
    (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout);
