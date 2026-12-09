import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/network/api_error.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../../../core/auth/phone_otp.dart';
import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_responsive.dart';

class OtpScreen extends ConsumerStatefulWidget {
  /// Registration data passed from RegisterScreen. The SMS code was already sent;
  /// the account is created once the mobile number is verified.
  final Map<String, String> regData;

  const OtpScreen({super.key, required this.regData});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  // 6 controllers + focus nodes, one per digit box
  final List<TextEditingController> _controllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes =
      List.generate(6, (_) => FocusNode());

  int _secondsLeft = 60;
  Timer? _timer;
  bool _verifying = false;
  bool _resending = false;

  String get _phone => widget.regData['phone'] ?? '';

  @override
  void initState() {
    super.initState();
    _startTimer();
    // Android may read the SMS by itself: finish without the user typing — also
    // when that happened before this screen opened.
    PhoneOtp.listen(_onAutoVerified);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ready = PhoneOtp.autoToken;
      if (ready != null) {
        _verify(phoneToken: ready);
      } else {
        _focusNodes[0].requestFocus();
      }
    });
  }

  void _onAutoVerified(String token) {
    if (mounted) _verify(phoneToken: token);
  }

  @override
  void dispose() {
    PhoneOtp.unlisten(_onAutoVerified);
    _timer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _secondsLeft = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft == 0) {
        t.cancel();
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  String get _enteredOtp =>
      _controllers.map((c) => c.text).join();

  bool get _isComplete => _enteredOtp.length == 6;

  void _onDigitChanged(int index, String value) {
    if (value.length == 1 && index < 5) {
      // Move to next box
      _focusNodes[index + 1].requestFocus();
    }
    if (value.isEmpty && index > 0) {
      // Move back on delete
      _focusNodes[index - 1].requestFocus();
    }
    // Auto-submit when all 6 filled
    if (_isComplete) _verify();
    setState(() {});
  }

  /// [phoneToken] is set when the phone was verified automatically.
  Future<void> _verify({String? phoneToken}) async {
    if ((phoneToken == null && !_isComplete) || _verifying) return;
    setState(() => _verifying = true);

    try {
      final notifier = ref.read(authProvider.notifier);
      if (phoneToken != null) {
        await notifier.verifyPhoneToken(phoneToken);
      } else {
        await notifier.verifyOtp(_phone, _enteredOtp);
      }

      // Mobile number confirmed: create the account.
      await notifier.register(
            widget.regData['name']     ?? '',
            widget.regData['email']    ?? '',
            widget.regData['password'] ?? '',
            _phone,
            acceptTerms: widget.regData['acceptTerms'] == 'true',
          );

      if (mounted) context.go('/home');
    } catch (e) {
      if (mounted) {
        // Clear boxes on wrong OTP so user can re-enter
        for (final c in _controllers) {
          c.clear();
        }
        _focusNodes[0].requestFocus();
        showSnack(context, apiMessage(e), error: true);
      }
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _resend() async {
    if (_secondsLeft > 0 || _resending) return;
    setState(() => _resending = true);
    try {
      final instant = await ref.read(authProvider.notifier).sendOtp(_phone);
      if (instant != null) {
        setState(() => _resending = false);
        await _verify(phoneToken: instant);
        return;
      }
      for (final c in _controllers) {
        c.clear();
      }
      _focusNodes[0].requestFocus();
      _startTimer();
      if (mounted) {
        showSnack(context, 'OTP resent successfully');
      }
    } catch (e) {
      if (mounted) {
        showSnack(context, apiMessage(e), error: true);
      }
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final maskedTarget =
        '+91 XXXXXX${_phone.length >= 4 ? _phone.substring(_phone.length - 4) : _phone}';

    return Scaffold(
      backgroundColor: c.page,
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: c.ink),
          onPressed: () => context.pop(),
        ),
        title: Row(
          children: [
            Icon(Icons.shopping_bag_rounded, color: c.accent, size: 22),
            const SizedBox(width: 8),
            Text(
              'Verify your mobile',
              style: TextStyle(
                color: c.ink,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: VrConstrained(
            maxWidth: 460,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 16),
                // ── Header ──────────────────────────────────
                Center(
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: c.accentTile,
                      shape: BoxShape.circle,
                      border: Border.all(color: c.accentLine),
                    ),
                    child: Icon(Icons.phone_android_rounded, size: 34, color: c.accent),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Enter OTP',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                    letterSpacing: -0.4,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text.rich(
                  TextSpan(
                    style: TextStyle(color: c.muted, fontSize: 14),
                    children: [
                      const TextSpan(text: 'We sent a 6-digit code to '),
                      TextSpan(
                        text: maskedTarget,
                        style: TextStyle(color: c.ink, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 34),
                // ── 6 OTP boxes ─────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(
                    6,
                    (i) => _OtpBox(
                      controller: _controllers[i],
                      focusNode: _focusNodes[i],
                      onChanged: (v) => _onDigitChanged(i, v),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                // ── Verify button ────────────────────────────
                GradientButton(
                  label: 'Verify & create account',
                  loading: _verifying,
                  onPressed: _isComplete ? _verify : null,
                ),
                const SizedBox(height: 24),
                // ── Timer + resend ───────────────────────────
                Center(
                  child: _secondsLeft > 0
                      ? Text.rich(
                          TextSpan(
                            style: TextStyle(color: c.muted, fontSize: 13),
                            children: [
                              const TextSpan(text: 'Resend OTP in '),
                              TextSpan(
                                text: '${_secondsLeft}s',
                                style: TextStyle(color: c.ink, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        )
                      : GestureDetector(
                          onTap: _resend,
                          child: _resending
                              ? SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: c.accent),
                                )
                              : Text(
                                  'Resend OTP',
                                  style: TextStyle(
                                    color: c.accentDeep,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                        ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: TextButton(
                    onPressed: () => context.pop(),
                    child: Text(
                      'Change details',
                      style: TextStyle(color: c.muted, fontSize: 13),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Single OTP digit box ──────────────────────────────────────────────────────

class _OtpBox extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;

  const _OtpBox({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return SizedBox(
      width: 46,
      height: 54,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        maxLength: 1,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: c.ink,
        ),
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: onChanged,
        decoration: InputDecoration(
          counterText: '',
          contentPadding: EdgeInsets.zero,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: controller.text.isEmpty ? c.line : c.ink,
              width: controller.text.isEmpty ? 1.2 : 1.8,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: c.accent, width: 2),
          ),
          filled: true,
          fillColor: c.surface,
        ),
      ),
    );
  }
}
