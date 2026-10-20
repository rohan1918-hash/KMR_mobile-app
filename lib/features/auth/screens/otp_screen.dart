import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/network/api_error.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../../../core/auth/phone_otp.dart';
import '../../../core/constants/app_colors.dart';

class OtpScreen extends ConsumerStatefulWidget {
  /// Registration data passed from RegisterScreen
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
  String get _email => widget.regData['email'] ?? '';
  bool get _isEmail => (widget.regData['channel'] ?? 'phone') == 'email';

  @override
  void initState() {
    super.initState();
    _startTimer();
    // Android may read the SMS by itself: finish without the user typing.
    if (!_isEmail) PhoneOtp.onAutoVerified = (token) => _verify(phoneToken: token);
    // Auto-focus first box
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => _focusNodes[0].requestFocus());
  }

  @override
  void dispose() {
    PhoneOtp.onAutoVerified = null;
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
      if (_isEmail) {
        // Step 1 of 2: email confirmed — now the SMS code for the mobile number.
        await notifier.verifyEmailOtp(_email, _enteredOtp);
        final instant = await notifier.sendOtp(_phone);
        if (instant == null) {
          if (mounted) context.pushReplacement('/otp', extra: {...widget.regData, 'channel': 'phone'});
          return;
        }
        await notifier.verifyPhoneToken(instant); // Android verified the number by itself
      } else if (phoneToken != null) {
        await notifier.verifyPhoneToken(phoneToken);
      } else {
        await notifier.verifyOtp(_phone, _enteredOtp);
      }

      // Both confirmed: create the account.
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
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(apiMessage(e)),
          backgroundColor: AppColors.error,
        ));
      }
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _resend() async {
    if (_secondsLeft > 0 || _resending) return;
    setState(() => _resending = true);
    try {
      if (_isEmail) {
        await ref.read(authProvider.notifier).sendEmailOtp(_email);
      } else {
        final instant = await ref.read(authProvider.notifier).sendOtp(_phone);
        if (instant != null) {
          setState(() => _resending = false);
          await _verify(phoneToken: instant);
          return;
        }
      }
      for (final c in _controllers) {
        c.clear();
      }
      _focusNodes[0].requestFocus();
      _startTimer();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('OTP resent successfully'),
          backgroundColor: AppColors.success,
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(apiMessage(e)),
          backgroundColor: AppColors.error,
        ));
      }
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final maskedTarget = _isEmail
        ? _email
        : '+91 XXXXXX${_phone.length >= 4 ? _phone.substring(_phone.length - 4) : _phone}';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textDark),
          onPressed: () => context.pop(),
        ),
        title: Row(
          children: [
            const Icon(Icons.shopping_bag, color: AppColors.primary, size: 22),
            const SizedBox(width: 8),
            Text(_isEmail ? 'Step 1 of 2 · Email' : 'Step 2 of 2 · Mobile',
                style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 16,
                    fontWeight: FontWeight.w600)),
          ],
        ),
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 32),
              // ── Header ──────────────────────────────────
              Icon(_isEmail ? Icons.mark_email_read_outlined : Icons.phone_android,
                  size: 52, color: AppColors.dark),
              const SizedBox(height: 16),
              const Text(
                'Enter OTP',
                style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text.rich(
                TextSpan(
                  style: const TextStyle(
                      color: AppColors.textGrey, fontSize: 14),
                  children: [
                    const TextSpan(text: 'We sent a 6-digit code to '),
                    TextSpan(
                      text: maskedTarget,
                      style: const TextStyle(
                          color: AppColors.textDark,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 36),
              // ── 6 OTP boxes ─────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(6, (i) => _OtpBox(
                      controller: _controllers[i],
                      focusNode: _focusNodes[i],
                      onChanged: (v) => _onDigitChanged(i, v),
                    )),
              ),
              const SizedBox(height: 28),
              // ── Verify button ────────────────────────────
              ElevatedButton(
                onPressed: (_isComplete && !_verifying) ? _verify : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.textDark,
                  disabledBackgroundColor: AppColors.border,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  elevation: 0,
                ),
                child: _verifying
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: AppColors.textDark),
                      )
                    : Text(_isEmail ? 'Verify email' : 'Verify & create account',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(height: 24),
              // ── Timer + resend ───────────────────────────
              Center(
                child: _secondsLeft > 0
                    ? Text.rich(
                        TextSpan(
                          style: const TextStyle(
                              color: AppColors.textGrey, fontSize: 13),
                          children: [
                            const TextSpan(text: 'Resend OTP in '),
                            TextSpan(
                              text: '${_secondsLeft}s',
                              style: const TextStyle(
                                  color: AppColors.dark,
                                  fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      )
                    : GestureDetector(
                        onTap: _resend,
                        child: _resending
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.blue),
                              )
                            : const Text(
                                'Resend OTP',
                                style: TextStyle(
                                    color: AppColors.blue,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    decoration: TextDecoration.underline),
                              ),
                      ),
              ),
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: () => context.pop(),
                  child: const Text('Change details',
                      style: TextStyle(
                          color: AppColors.textGrey, fontSize: 13)),
                ),
              ),
            ],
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
    return SizedBox(
      width: 46,
      height: 54,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        maxLength: 1,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark),
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: onChanged,
        decoration: InputDecoration(
          counterText: '',
          contentPadding: EdgeInsets.zero,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(
              color: controller.text.isEmpty
                  ? AppColors.border
                  : AppColors.dark,
              width: controller.text.isEmpty ? 1 : 2,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide:
                const BorderSide(color: AppColors.primary, width: 2),
          ),
          filled: true,
          fillColor: Colors.white,
        ),
      ),
    );
  }
}
