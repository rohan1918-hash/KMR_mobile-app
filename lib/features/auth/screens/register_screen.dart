import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_error.dart';
import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_responsive.dart';
import '../../legal/screens/legal_document_screen.dart';
import '../providers/auth_provider.dart';
import 'auth_widgets.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _pass2Ctrl = TextEditingController();
  bool _obscure1 = true;
  bool _obscure2 = true;
  bool _loading = false;
  bool _accepted = false;
  bool _showTermsError = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    _pass2Ctrl.dispose();
    super.dispose();
  }

  Future<void> _sendOtpAndNavigate() async {
    FocusScope.of(context).unfocus();
    final valid = _formKey.currentState!.validate();
    setState(() => _showTermsError = !_accepted);
    if (!valid || !_accepted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final notifier = ref.read(authProvider.notifier);
      // Taken email/phone? Say so before anyone waits for a code.
      await notifier.signupCheck(_emailCtrl.text.trim(), _phoneCtrl.text.trim());
      // The SMS code for the mobile number (the email isn't confirmed by code).
      // If Android verifies the number instantly, the OTP screen finishes by itself.
      await notifier.sendOtp(_phoneCtrl.text.trim());
      if (mounted) {
        // The OTP screen creates the account once the number is verified.
        context.push('/otp', extra: {
          'name': _nameCtrl.text.trim(),
          'email': _emailCtrl.text.trim(),
          'phone': _phoneCtrl.text.trim(),
          'password': _passCtrl.text,
          'acceptTerms': 'true',
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = apiMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openLegal(String slug, String title) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => LegalDocumentScreen(slug: slug, title: title)));

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Scaffold(
      backgroundColor: c.page,
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          AuthHeader(
            title: 'Create account',
            subtitle: 'Quick sign up for fresh local delivery',
            trailing: GestureDetector(
              onTap: () => context.go('/login'),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
                ),
                child: const Text('Sign in', style: TextStyle(color: Brand.saffronLight, fontSize: 12.5, fontWeight: FontWeight.w600)),
              ),
            ),
          ),
          VrConstrained(
            maxWidth: 500,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
            child: Form(
              key: _formKey,
              child: AutofillGroup(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (_error != null) ...[
                    NoticeBox(text: _error!, icon: Icons.error_outline_rounded, fg: c.danger, bg: c.dangerBg),
                    const SizedBox(height: 14),
                  ],
                  NoticeBox(
                    text: 'We\'ll confirm your mobile number with an SMS code.',
                    icon: Icons.verified_user_outlined,
                    fg: Brand.violetDeep,
                    bg: c.accentSoft,
                  ),
                  const SizedBox(height: 16),
                  AppCard(
                    radius: 22,
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      const FieldLabel('Full name'),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _nameCtrl,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.name],
                        decoration: inputDecoration(hintText: 'First and last name', icon: Icons.person_outline_rounded),
                        validator: (v) {
                          final t = v?.trim() ?? '';
                          if (t.isEmpty) return 'Enter your name';
                          if (t.length < 2) return 'Name is too short';
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      const FieldLabel('Mobile number'),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.telephoneNumberNational],
                        maxLength: 10,
                        decoration: inputDecoration(hintText: '10-digit mobile number', icon: Icons.phone_outlined).copyWith(
                          counterText: '',
                          prefixIcon: Padding(
                            padding: const EdgeInsets.only(left: 14, right: 8),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              Icon(Icons.phone_outlined, size: 20, color: c.muted),
                              const SizedBox(width: 10),
                              Text('+91', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.ink)),
                              const SizedBox(width: 10),
                              SizedBox(height: 22, child: VerticalDivider(width: 1, color: c.line)),
                            ]),
                          ),
                        ),
                        validator: (v) {
                          final t = (v ?? '').trim();
                          if (t.isEmpty) return 'Enter your mobile number';
                          if (!RegExp(r'^[6-9]\d{9}$').hasMatch(t)) return 'Enter a valid 10-digit mobile number';
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      const FieldLabel('Email'),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        autocorrect: false,
                        decoration: inputDecoration(hintText: 'you@example.com', icon: Icons.mail_outline_rounded).copyWith(
                          helperText: 'Order receipts and updates are sent here.',
                          helperMaxLines: 2,
                          helperStyle: TextStyle(color: c.muted, fontSize: 12),
                        ),
                        validator: (v) {
                          final t = v?.trim() ?? '';
                          if (t.isEmpty) return 'Enter your email';
                          if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)) return 'Enter a valid email address';
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      const FieldLabel('Password'),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _passCtrl,
                        obscureText: _obscure1,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.newPassword],
                        decoration: inputDecoration(hintText: 'At least 8 characters', icon: Icons.lock_outline_rounded).copyWith(
                          suffixIcon: IconButton(
                            icon: Icon(_obscure1 ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: c.muted, size: 20),
                            onPressed: () => setState(() => _obscure1 = !_obscure1),
                          ),
                        ),
                        validator: (v) {
                          final t = v ?? '';
                          if (t.isEmpty) return 'Create a password';
                          if (t.length < 8) return 'Use at least 8 characters';
                          if (t.length > 72) return 'Use at most 72 characters';
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      const FieldLabel('Confirm password'),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _pass2Ctrl,
                        obscureText: _obscure2,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _sendOtpAndNavigate(),
                        decoration: inputDecoration(hintText: 'Type it again', icon: Icons.lock_outline_rounded).copyWith(
                          suffixIcon: IconButton(
                            icon: Icon(_obscure2 ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: c.muted, size: 20),
                            onPressed: () => setState(() => _obscure2 = !_obscure2),
                          ),
                        ),
                        validator: (v) => v != _passCtrl.text ? "Passwords don't match" : null,
                      ),
                    ]),
                  ),
                  const SizedBox(height: 14),
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => setState(() {
                      _accepted = !_accepted;
                      if (_accepted) _showTermsError = false;
                    }),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Checkbox(
                        value: _accepted,
                        onChanged: (v) => setState(() {
                          _accepted = v ?? false;
                          if (_accepted) _showTermsError = false;
                        }),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text.rich(TextSpan(
                            style: TextStyle(fontSize: 13, color: c.inkSoft, height: 1.45),
                            children: [
                              const TextSpan(text: 'I agree to the '),
                              TextSpan(
                                text: 'Terms of Use',
                                style: TextStyle(color: c.actionAccent, fontWeight: FontWeight.w600),
                                recognizer: TapGestureRecognizer()..onTap = () => _openLegal('terms-of-use', 'Terms of Use'),
                              ),
                              const TextSpan(text: ' and '),
                              TextSpan(
                                text: 'Privacy Policy',
                                style: TextStyle(color: c.actionAccent, fontWeight: FontWeight.w600),
                                recognizer: TapGestureRecognizer()..onTap = () => _openLegal('privacy-policy', 'Privacy Policy'),
                              ),
                              const TextSpan(text: ', and I am 18 or older.'),
                            ],
                          )),
                        ),
                      ),
                    ]),
                  ),
                  if (_showTermsError)
                    Padding(
                      padding: const EdgeInsets.only(left: 12, bottom: 4),
                      child: Text('Please accept the Terms of Use and Privacy Policy to continue.',
                          style: TextStyle(color: c.danger, fontSize: 12)),
                    ),
                  const SizedBox(height: 12),
                  PrimaryButton(
                    label: 'Continue',
                    loading: _loading,
                    onPressed: _sendOtpAndNavigate,
                  ),
                  const SizedBox(height: 18),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text('Already have an account? ', style: TextStyle(color: c.muted, fontSize: 13.5)),
                    GestureDetector(
                      onTap: () => context.go('/login'),
                      child: Text('Sign in',
                          style: TextStyle(color: c.actionAccent, fontSize: 13.5, fontWeight: FontWeight.w600)),
                    ),
                  ]),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
