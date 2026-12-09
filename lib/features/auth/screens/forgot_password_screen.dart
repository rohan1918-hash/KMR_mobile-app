import 'package:flutter/material.dart';
import '../../../core/network/api_error.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_responsive.dart';
import '../providers/auth_provider.dart';
import '../../../core/auth/phone_otp.dart';
import 'auth_widgets.dart';

/// Two-step password recovery:
///   1. Enter email or phone → a reset code is sent (email: by us; phone: an SMS
///      from Firebase).
///   2. Enter the code + a new password → password is reset.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _idCtrl   = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _requestKey = GlobalKey<FormState>();
  final _resetKey   = GlobalKey<FormState>();

  int _step = 1;          // 1 = request code, 2 = reset
  bool _loading = false;
  bool _obscure = true;
  /// Set when Android verified the phone by itself (no code to type).
  String? _phoneToken;

  @override
  void initState() {
    super.initState();
    PhoneOtp.listen(_onAutoVerified);
  }

  void _onAutoVerified(String token) {
    if (mounted) setState(() => _phoneToken = token);
  }

  @override
  void dispose() {
    PhoneOtp.unlisten(_onAutoVerified);
    _idCtrl.dispose();
    _codeCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  String get _identifier => _idCtrl.text.trim();

  /// The 10-digit number if the user typed a phone, else null (email).
  String? get _phone {
    final d = _identifier.replaceAll(RegExp(r'\D'), '');
    if (_identifier.contains('@')) return null;
    if (d.length == 12 && d.startsWith('91')) return d.substring(2);
    return d.length == 10 ? d : null;
  }

  Future<void> _sendCode() async {
    if (!_requestKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final phone = _phone;
      String msg;
      if (phone != null) {
        _phoneToken = await PhoneOtp.send(phone);
        msg = _phoneToken != null ? 'Phone number verified.' : 'We sent an SMS code to +91 $phone.';
      } else {
        msg = await ref.read(authProvider.notifier).forgotPassword(_identifier);
      }
      if (mounted) {
        setState(() => _step = 2);
        showSnack(context, msg);
      }
    } catch (e) {
      if (mounted) showSnack(context, apiMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _reset() async {
    if (!_resetKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final auth = ref.read(authProvider.notifier);
      if (_phone != null) {
        final token = _phoneToken ?? await PhoneOtp.confirm(_codeCtrl.text.trim());
        await auth.resetPasswordWithPhone(token, _passCtrl.text.trim());
      } else {
        await auth.resetPassword(_identifier, _codeCtrl.text.trim(), _passCtrl.text.trim());
      }
      if (mounted) {
        showSnack(context, 'Password reset. Please sign in.');
        context.go('/login');
      }
    } catch (e) {
      if (mounted) showSnack(context, apiMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Scaffold(
      backgroundColor: c.page,
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: c.ink),
          onPressed: () => _step == 2 ? setState(() => _step = 1) : context.go('/login'),
        ),
        title: const Text('Reset password'),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: VrConstrained(
            maxWidth: 480,
            child: _step == 1 ? _requestStep(c) : _resetStep(c),
          ),
        ),
      ),
    );
  }

  Widget _requestStep(VrColors c) => Form(
        key: _requestKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: c.accentTile,
                  shape: BoxShape.circle,
                  border: Border.all(color: c.accentLine),
                ),
                child: Icon(Icons.lock_reset_rounded, size: 36, color: c.accent),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Forgot your password?',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: c.ink, letterSpacing: -0.3),
            ),
            const SizedBox(height: 8),
            Text(
              'Enter your registered email or mobile number and we\'ll send you a reset code.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: c.muted, height: 1.45),
            ),
            const SizedBox(height: 26),
            const FieldLabel('Email or mobile number'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _idCtrl,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: inputDecoration(hintText: 'you@example.com or 10-digit number', icon: Icons.person_outline_rounded),
              validator: (v) {
                final t = v?.trim() ?? '';
                if (t.isEmpty) return 'Enter your email or mobile number';
                if (!t.contains('@') && _phone == null) return 'Enter a valid email or 10-digit mobile number';
                return null;
              },
            ),
            const SizedBox(height: 20),
            PrimaryButton(label: 'Send reset code', loading: _loading, onPressed: _sendCode),
          ],
        ),
      );

  Widget _resetStep(VrColors c) => Form(
        key: _resetKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: c.accentTile,
                  shape: BoxShape.circle,
                  border: Border.all(color: c.accentLine),
                ),
                child: Icon(Icons.mark_email_read_outlined, size: 34, color: c.accent),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Enter code & new password',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: c.ink, letterSpacing: -0.3),
            ),
            const SizedBox(height: 8),
            Text(
              _phoneToken != null
                  ? 'Your phone number is verified. Choose a new password.'
                  : _phone != null
                      ? 'We sent a 6-digit SMS code to +91 $_phone.'
                      : 'We sent a 6-digit code to $_identifier.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: c.muted, height: 1.45),
            ),
            const SizedBox(height: 26),
            if (_phoneToken == null) ...[
              const FieldLabel('Reset code'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _codeCtrl,
                keyboardType: TextInputType.number,
                maxLength: 6,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: inputDecoration(hintText: '6-digit code', icon: Icons.pin_outlined).copyWith(counterText: ''),
                validator: (v) => (v == null || v.trim().length != 6) ? 'Enter the 6-digit code' : null,
              ),
              const SizedBox(height: 14),
            ],
            const FieldLabel('New password'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _passCtrl,
              obscureText: _obscure,
              decoration: inputDecoration(hintText: 'At least 8 characters', icon: Icons.lock_outline_rounded).copyWith(
                suffixIcon: IconButton(
                  icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                      color: c.muted, size: 20),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: (v) => (v == null || v.length < 8) ? 'Use at least 8 characters' : null,
            ),
            const SizedBox(height: 20),
            PrimaryButton(label: 'Reset password', loading: _loading, onPressed: _reset),
            const SizedBox(height: 12),
            if (_phoneToken == null)
              Center(
                child: TextButton(
                  onPressed: _loading ? null : _sendCode,
                  child: const Text('Resend code'),
                ),
              ),
          ],
        ),
      );
}
