import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../auth/providers/auth_provider.dart';
import '../models/coupon_models.dart';
import '../services/checkout_service.dart';

/// Available coupons from GET /api/coupons (seller & platform offers).
final availableCouponsProvider = FutureProvider.autoDispose<List<AvailableCoupon>>((ref) async {
  final user = await ref.watch(authProvider.future);
  if (user == null) return const [];
  try {
    return await CheckoutService.availableCoupons();
  } on DioException catch (e) {
    if (e.response?.statusCode == 401 || e.response?.statusCode == 403) return const [];
    rethrow;
  }
});

class AppliedCouponState {
  final String? rememberedCode;
  final CouponResult? result;
  final double? evaluatedSubtotal;
  final bool loading;
  final bool hydrated;
  final String? lastError;

  const AppliedCouponState({
    this.rememberedCode,
    this.result,
    this.evaluatedSubtotal,
    this.loading = false,
    this.hydrated = false,
    this.lastError,
  });

  CouponResult? get activeResult => (result != null && result!.valid) ? result : null;
  String? get activeCode => activeResult?.code;
  double get discount => activeResult?.discount ?? 0;

  AppliedCouponState copyWith({
    String? rememberedCode,
    bool clearRememberedCode = false,
    CouponResult? result,
    bool clearResult = false,
    double? evaluatedSubtotal,
    bool clearEvaluatedSubtotal = false,
    bool? loading,
    bool? hydrated,
    String? lastError,
    bool clearError = false,
  }) =>
      AppliedCouponState(
        rememberedCode: clearRememberedCode ? null : (rememberedCode ?? this.rememberedCode),
        result: clearResult ? null : (result ?? this.result),
        evaluatedSubtotal: clearEvaluatedSubtotal ? null : (evaluatedSubtotal ?? this.evaluatedSubtotal),
        loading: loading ?? this.loading,
        hydrated: hydrated ?? this.hydrated,
        lastError: clearError ? null : (lastError ?? this.lastError),
      );
}

final appliedCouponProvider =
    NotifierProvider<AppliedCouponNotifier, AppliedCouponState>(AppliedCouponNotifier.new);

/// Remembers a customer/seller coupon across Cart, Checkout, and app restarts,
/// and automatically applies whatever discount the server computes for the current basket.
class AppliedCouponNotifier extends Notifier<AppliedCouponState> {
  static const _prefsKey = 'remembered_coupon_code';
  bool _hydrating = false;
  bool _syncing = false;
  bool _disposed = false;
  double? _pendingSyncSubtotal;
  String? _requestedCode;
  double? _requestedSubtotal;

  @override
  AppliedCouponState build() {
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
      _pendingSyncSubtotal = null;
    });
    Future.microtask(_hydrate);
    return const AppliedCouponState();
  }

  Future<void> _hydrate() async {
    if (_disposed || _hydrating || state.hydrated) return;
    _hydrating = true;
    String? saved;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey)?.trim().toUpperCase();
      if (raw != null && raw.isNotEmpty) saved = raw;
    } catch (_) {
      // Tests without mocked storage still work cleanly in memory.
    } finally {
      _hydrating = false;
    }
    if (_disposed) return;
    state = state.copyWith(rememberedCode: saved, hydrated: true);
    final pending = _pendingSyncSubtotal;
    _pendingSyncSubtotal = null;
    if (saved != null && pending != null && pending > 0) {
      _requestedCode = saved;
      _requestedSubtotal = pending;
      await _revalidate(saved, pending);
    }
  }

  Future<void> _saveCode(String code) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, code);
    } catch (_) {}
  }

  Future<void> _clearSavedCode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefsKey);
    } catch (_) {}
  }

  /// Called when Cart or Checkout renders with a subtotal > 0 so a remembered
  /// coupon automatically applies or refreshes its server discount whenever totals change.
  void syncForSubtotal(double subtotal) {
    if (_disposed || subtotal <= 0) return;
    if (!state.hydrated) {
      _pendingSyncSubtotal = subtotal;
      return;
    }
    final code = state.rememberedCode;
    if (code == null || code.isEmpty) return;
    if (_requestedCode == code && _requestedSubtotal != null && (_requestedSubtotal! - subtotal).abs() < 0.01) {
      return;
    }
    final eval = state.evaluatedSubtotal;
    if (eval != null && (eval - subtotal).abs() < 0.01 && state.result != null) {
      _requestedCode = code;
      _requestedSubtotal = subtotal;
      return;
    }
    if (_syncing) {
      _pendingSyncSubtotal = subtotal;
      return;
    }
    _requestedCode = code;
    _requestedSubtotal = subtotal;
    Future.microtask(() => _revalidate(code, subtotal));
  }

  Future<void> _revalidate(String code, double subtotal) async {
    if (_disposed || _syncing || subtotal <= 0) return;
    _syncing = true;
    state = state.copyWith(loading: true, clearError: true);
    try {
      final res = await CheckoutService.previewCoupon(code, subtotal);
      if (_disposed || state.rememberedCode != code) return;
      if (res.valid) {
        final normalized = res.code.isEmpty ? code : res.code.trim().toUpperCase();
        if (normalized != code) await _saveCode(normalized);
        if (_disposed) return;
        _requestedCode = normalized;
        _requestedSubtotal = subtotal;
        state = state.copyWith(
          rememberedCode: normalized,
          result: res,
          evaluatedSubtotal: subtotal,
          loading: false,
          clearError: true,
        );
      } else {
        final msg = res.message.toLowerCase();
        final permanentlyInvalid = msg.contains('expired') ||
            msg.contains('invalid') ||
            msg.contains('not found') ||
            msg.contains('already used') ||
            msg.contains('limit');
        if (permanentlyInvalid) {
          await _clearSavedCode();
          if (_disposed) return;
          _requestedCode = null;
          _requestedSubtotal = null;
          state = state.copyWith(
            clearRememberedCode: true,
            clearResult: true,
            evaluatedSubtotal: subtotal,
            loading: false,
            lastError: res.message,
          );
        } else {
          // Keep remembered code (e.g. minimum order amount not yet met).
          state = state.copyWith(
            result: res,
            evaluatedSubtotal: subtotal,
            loading: false,
            lastError: res.message,
          );
        }
      }
    } catch (_) {
      if (!_disposed) state = state.copyWith(loading: false);
    } finally {
      _syncing = false;
      final next = _pendingSyncSubtotal;
      _pendingSyncSubtotal = null;
      final activeCode = _disposed ? null : state.rememberedCode;
      if (next != null && next > 0 && activeCode != null && (state.evaluatedSubtotal == null || (state.evaluatedSubtotal! - next).abs() >= 0.01)) {
        _requestedCode = activeCode;
        _requestedSubtotal = next;
        Future.microtask(() => _revalidate(activeCode, next));
      }
    }
  }

  /// Explicitly apply a coupon entered or tapped by the user.
  /// Returns null on valid apply, or the error/validation message to show.
  Future<String?> apply(String rawCode, double cartTotal) async {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty) return 'Enter a coupon code';
    _requestedCode = code;
    _requestedSubtotal = cartTotal;
    state = state.copyWith(loading: true, clearError: true);
    try {
      final res = await CheckoutService.previewCoupon(code, cartTotal);
      if (_disposed) return null;
      if (res.valid) {
        final normalized = res.code.isEmpty ? code : res.code.trim().toUpperCase();
        await _saveCode(normalized);
        if (_disposed) return null;
        _requestedCode = normalized;
        _requestedSubtotal = cartTotal;
        state = state.copyWith(
          rememberedCode: normalized,
          result: res,
          evaluatedSubtotal: cartTotal,
          loading: false,
          hydrated: true,
          clearError: true,
        );
        return null;
      }
      final msg = res.message.isNotEmpty ? res.message : 'Coupon cannot be applied to this order.';
      state = state.copyWith(
        loading: false,
        hydrated: true,
        lastError: msg,
      );
      return msg;
    } catch (_) {
      const msg = "Couldn't apply the coupon. Try again.";
      if (!_disposed) state = state.copyWith(loading: false, hydrated: true, lastError: msg);
      return msg;
    }
  }

  Future<void> remove() async {
    _pendingSyncSubtotal = null;
    _requestedCode = null;
    _requestedSubtotal = null;
    await _clearSavedCode();
    if (!_disposed) state = const AppliedCouponState(hydrated: true);
  }
}
