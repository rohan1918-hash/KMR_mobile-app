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
  final List<String> rememberedCodes;
  final CouponResult? result;
  final double? evaluatedSubtotal;
  final bool loading;
  final bool hydrated;
  final String? lastError;

  const AppliedCouponState({
    this.rememberedCodes = const [],
    this.result,
    this.evaluatedSubtotal,
    this.loading = false,
    this.hydrated = false,
    this.lastError,
  });

  String? get rememberedCode => rememberedCodes.isEmpty ? null : rememberedCodes.first;
  CouponResult? get activeResult => (result != null && result!.valid) ? result : null;
  List<String> get activeCodes => activeResult?.appliedCodes ?? const [];
  String? get activeCode => activeCodes.isEmpty ? null : activeCodes.join(', ');
  List<AppliedCouponLine> get appliedLines {
    final res = activeResult;
    if (res == null) return const [];
    if (res.applied.isNotEmpty) return res.applied;
    if (res.code.isEmpty) return const [];
    return [
      AppliedCouponLine(
        code: res.code,
        shopId: res.shopId,
        shopName: res.shopName,
        eligibleAmount: res.eligibleAmount,
        discount: res.discount,
        freeDelivery: res.freeDelivery,
        message: res.message,
      ),
    ];
  }

  double get discount => activeResult?.discount ?? 0;

  AppliedCouponState copyWith({
    List<String>? rememberedCodes,
    bool clearRememberedCodes = false,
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
        rememberedCodes: clearRememberedCodes ? const [] : (rememberedCodes ?? this.rememberedCodes),
        result: clearResult ? null : (result ?? this.result),
        evaluatedSubtotal: clearEvaluatedSubtotal ? null : (evaluatedSubtotal ?? this.evaluatedSubtotal),
        loading: loading ?? this.loading,
        hydrated: hydrated ?? this.hydrated,
        lastError: clearError ? null : (lastError ?? this.lastError),
      );
}

final appliedCouponProvider =
    NotifierProvider<AppliedCouponNotifier, AppliedCouponState>(AppliedCouponNotifier.new);

/// Remembers customer & multi-seller coupons across Cart, Checkout, and app restarts,
/// isolating discounts cleanly per seller and keeping server-validated amounts synced.
class AppliedCouponNotifier extends Notifier<AppliedCouponState> {
  static const _prefsKey = 'remembered_coupon_code';
  static const _prefsListKey = 'remembered_coupon_codes';
  bool _hydrating = false;
  bool _syncing = false;
  bool _disposed = false;
  double? _pendingSyncSubtotal;
  String? _requestedKey;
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
    List<String> saved = const [];
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_prefsListKey);
      if (list != null && list.isNotEmpty) {
        saved = [
          for (final c in list)
            if (c.trim().isNotEmpty) c.trim().toUpperCase(),
        ];
      } else {
        final raw = prefs.getString(_prefsKey)?.trim().toUpperCase();
        if (raw != null && raw.isNotEmpty) saved = [raw];
      }
    } catch (_) {
      // Tests without mocked storage still work cleanly in memory.
    } finally {
      _hydrating = false;
    }
    if (_disposed) return;
    state = state.copyWith(rememberedCodes: saved, hydrated: true);
    final pending = _pendingSyncSubtotal;
    _pendingSyncSubtotal = null;
    if (saved.isNotEmpty && pending != null && pending > 0) {
      _requestedKey = saved.join(',');
      _requestedSubtotal = pending;
      await _revalidate(saved, pending);
    }
  }

  Future<void> _saveCodes(List<String> codes) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (codes.isEmpty) {
        await prefs.remove(_prefsKey);
        await prefs.remove(_prefsListKey);
      } else {
        await prefs.setStringList(_prefsListKey, codes);
        await prefs.setString(_prefsKey, codes.first);
      }
    } catch (_) {}
  }

  void syncForSubtotal(double subtotal) {
    if (_disposed) return;
    if (subtotal <= 0) {
      _pendingSyncSubtotal = null;
      _requestedKey = null;
      _requestedSubtotal = null;
      if (state.result != null || state.evaluatedSubtotal != null) {
        Future.microtask(() {
          if (!_disposed) state = state.copyWith(clearResult: true, clearEvaluatedSubtotal: true);
        });
      }
      return;
    }
    if (!state.hydrated) {
      _pendingSyncSubtotal = subtotal;
      return;
    }
    final codes = state.rememberedCodes;
    if (codes.isEmpty) return;
    final key = codes.join(',');
    if (_requestedKey == key && _requestedSubtotal != null && (_requestedSubtotal! - subtotal).abs() < 0.01) {
      return;
    }
    final eval = state.evaluatedSubtotal;
    if (eval != null && (eval - subtotal).abs() < 0.01 && state.result != null) {
      _requestedKey = key;
      _requestedSubtotal = subtotal;
      return;
    }
    if (_syncing) {
      _pendingSyncSubtotal = subtotal;
      return;
    }
    _requestedKey = key;
    _requestedSubtotal = subtotal;
    Future.microtask(() => _revalidate(codes, subtotal));
  }

  Future<void> _revalidate(List<String> codes, double subtotal) async {
    if (_disposed || _syncing || subtotal <= 0 || codes.isEmpty) return;
    _syncing = true;
    state = state.copyWith(loading: true, clearError: true);
    final joined = codes.join(',');
    try {
      final res = await CheckoutService.previewCoupons(codes, subtotal);
      if (_disposed || state.rememberedCodes.join(',') != joined) return;
      if (res.valid) {
        final normalized = res.appliedCodes.isEmpty ? codes : res.appliedCodes;
        if (normalized.join(',') != joined) await _saveCodes(normalized);
        if (_disposed) return;
        _requestedKey = normalized.join(',');
        _requestedSubtotal = subtotal;
        state = state.copyWith(
          rememberedCodes: normalized,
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
            msg.contains('limit') ||
            msg.contains('disabled');
        if (permanentlyInvalid) {
          await _saveCodes(const []);
          if (_disposed) return;
          _requestedKey = null;
          _requestedSubtotal = null;
          state = state.copyWith(
            clearRememberedCodes: true,
            clearResult: true,
            evaluatedSubtotal: subtotal,
            loading: false,
            lastError: res.message,
          );
        } else {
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
      final activeCodes = _disposed ? const <String>[] : state.rememberedCodes;
      if (next != null && next > 0 && activeCodes.isNotEmpty && (state.evaluatedSubtotal == null || (state.evaluatedSubtotal! - next).abs() >= 0.01)) {
        _requestedKey = activeCodes.join(',');
        _requestedSubtotal = next;
        Future.microtask(() => _revalidate(activeCodes, next));
      }
    }
  }

  /// Apply a coupon (keeps different sellers' active coupons; swaps any coupon from the same seller).
  Future<String?> apply(String rawCode, double cartTotal) async {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty) return 'Enter a coupon code';

    final existing = state.activeCodes;
    final candidates = [
      ...existing.where((c) => c != code),
      code,
    ];
    _requestedKey = candidates.join(',');
    _requestedSubtotal = cartTotal;
    state = state.copyWith(loading: true, clearError: true);

    try {
      CouponResult res = await CheckoutService.previewCoupons(candidates, cartTotal);
      if (_disposed) return null;

      // If user applied a second coupon from the SAME seller, validate it standalone and swap.
      if (!res.valid && existing.isNotEmpty && res.message.toLowerCase().contains('one')) {
        final single = await CheckoutService.previewCoupon(code, cartTotal);
        if (_disposed) return null;
        if (single.valid) {
          final remainingOtherSellers = [
            for (final line in state.appliedLines)
              if (line.code != code && line.shopId != single.shopId) line.code,
          ];
          final merged = [...remainingOtherSellers, code];
          res = merged.length == 1 ? single : await CheckoutService.previewCoupons(merged, cartTotal);
        } else {
          res = single;
        }
      }

      if (_disposed) return null;
      if (res.valid) {
        final normalized = res.appliedCodes.isEmpty ? [code] : res.appliedCodes;
        await _saveCodes(normalized);
        if (_disposed) return null;
        _requestedKey = normalized.join(',');
        _requestedSubtotal = cartTotal;
        state = state.copyWith(
          rememberedCodes: normalized,
          result: res,
          evaluatedSubtotal: cartTotal,
          loading: false,
          hydrated: true,
          clearError: true,
        );
        return null;
      }

      final msg = res.message.isNotEmpty ? res.message : 'Coupon cannot be applied to this order.';
      state = state.copyWith(loading: false, hydrated: true, lastError: msg);
      return msg;
    } catch (_) {
      const msg = "Couldn't apply the coupon. Try again.";
      if (!_disposed) state = state.copyWith(loading: false, hydrated: true, lastError: msg);
      return msg;
    }
  }

  Future<void> removeCode(String code, double cartTotal) async {
    final remaining = state.activeCodes.where((c) => c != code).toList();
    if (remaining.isEmpty) {
      await remove();
      return;
    }
    await _saveCodes(remaining);
    if (_disposed) return;
    _requestedKey = remaining.join(',');
    _requestedSubtotal = cartTotal;
    await _revalidate(remaining, cartTotal);
  }

  Future<void> remove() async {
    _pendingSyncSubtotal = null;
    _requestedKey = null;
    _requestedSubtotal = null;
    await _saveCodes(const []);
    if (!_disposed) state = const AppliedCouponState(hydrated: true);
  }
}
