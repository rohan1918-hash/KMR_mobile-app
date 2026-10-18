import 'package:flutter_riverpod/flutter_riverpod.dart';

extension AsyncView<T> on AsyncValue<T> {
  /// Like [when], tuned for screens:
  /// - while a request is in flight after an error (Retry, sign-in), show the
  ///   loader — never the old error;
  /// - pull-to-refresh keeps the loaded content on screen;
  /// - otherwise the data, or the error from the latest request.
  R view<R>({
    required R Function(T data) data,
    required R Function(Object error, StackTrace stackTrace) error,
    required R Function() loading,
  }) {
    if (isLoading && (hasError || !hasValue)) return loading();
    return when(data: data, error: error, loading: loading);
  }
}
