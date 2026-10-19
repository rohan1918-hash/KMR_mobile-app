import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_error.dart';
import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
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
  String _channel = 'phone'; // 'phone' (SMS OTP) or 'email' (email code)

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
      if (_channel == 'email') {
        await notifier.sendEmailOtp(_emailCtrl.text.trim());
      } else {
        final instant = await notifier.sendOtp(_phoneCtrl.text.trim());
        if (instant != null) {
          // Android verified the number by itself: no code to type.
          await notifier.verifyPhoneToken(instant);
          await notifier.register(_nameCtrl.text.trim(), _emailCtrl.text.trim(), _passCtrl.text,
              _phoneCtrl.text.trim(), acceptTerms: true);
          if (mounted) context.go('/home');
          return;
        }
      }
      if (mounted) {
        // The OTP screen creates the account once the code is verified.
        context.push('/otp', extra: {
          'name': _nameCtrl.text.trim(),
          'email': _emailCtrl.text.trim(),
          'phone': _phoneCtrl.text.trim(),
          'password': _passCtrl.text,
          'channel': _channel,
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
    return Scaffold(
      backgroundColor: Brand.page,
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Stack(children: [
            const AuthHeader(title: 'Create your account', subtitle: 'Fresh groceries, saffron, dry fruits and more — delivered fast.'),
            Positioned(
              top: MediaQuery.of(context).padding.top + 4,
              right: 8,
              child: TextButton(
                onPressed: () => context.go('/login'),
                child: const Text('Sign in', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              ),
            ),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            child: Form(
              key: _formKey,
              child: AutofillGroup(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (_error != null) ...[
                    NoticeBox(text: _error!, icon: Icons.error_outline_rounded, fg: Brand.danger, bg: Brand.dangerBg),
                    const SizedBox(height: 14),
                  ],
                  const FieldLabel('Verify with'),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                      child: _ChannelChip(
                        label: 'SMS code',
                        icon: Icons.sms_outlined,
                        selected: _channel == 'phone',
                        onTap: () => setState(() => _channel = 'phone'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ChannelChip(
                        label: 'Email code',
                        icon: Icons.alternate_email,
                        selected: _channel == 'email',
                        onTap: () => setState(() => _channel = 'email'),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 18),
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
                  FieldLabel(_channel == 'email' ? 'Mobile number (optional)' : 'Mobile number'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.telephoneNumberNational],
                    maxLength: 10,
                    decoration: inputDecoration(hintText: '10-digit mobile number', icon: Icons.phone_outlined)
                        .copyWith(counterText: '', prefixText: '+91  '),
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
                    decoration: inputDecoration(hintText: 'you@example.com', icon: Icons.mail_outline_rounded),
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
                        icon: Icon(_obscure1 ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: Brand.muted, size: 20),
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
                        icon: Icon(_obscure2 ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: Brand.muted, size: 20),
                        onPressed: () => setState(() => _obscure2 = !_obscure2),
                      ),
                    ),
                    validator: (v) => v != _passCtrl.text ? "Passwords don't match" : null,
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
                            style: const TextStyle(fontSize: 13, color: Brand.inkSoft, height: 1.45),
                            children: [
                              const TextSpan(text: 'I agree to the '),
                              TextSpan(
                                text: 'Terms of Use',
                                style: const TextStyle(color: Brand.violet, fontWeight: FontWeight.w600),
                                recognizer: TapGestureRecognizer()..onTap = () => _openLegal('terms-of-use', 'Terms of Use'),
                              ),
                              const TextSpan(text: ' and '),
                              TextSpan(
                                text: 'Privacy Policy',
                                style: const TextStyle(color: Brand.violet, fontWeight: FontWeight.w600),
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
                    const Padding(
                      padding: EdgeInsets.only(left: 12, bottom: 4),
                      child: Text('Please accept the Terms of Use and Privacy Policy to continue.',
                          style: TextStyle(color: Brand.danger, fontSize: 12)),
                    ),
                  const SizedBox(height: 12),
                  PrimaryButton(
                    label: _channel == 'email' ? 'Email me a code' : 'Send OTP',
                    loading: _loading,
                    onPressed: _sendOtpAndNavigate,
                  ),
                  const SizedBox(height: 18),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Text('Already have an account? ', style: TextStyle(color: Brand.muted, fontSize: 13)),
                    GestureDetector(
                      onTap: () => context.go('/login'),
                      child: const Text('Sign in',
                          style: TextStyle(color: Brand.violet, fontSize: 13, fontWeight: FontWeight.w700)),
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

class _ChannelChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ChannelChip({required this.label, required this.icon, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? Brand.lavender : Colors.white,
            border: Border.all(color: selected ? Brand.violet : Brand.line, width: selected ? 1.5 : 1),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 18, color: selected ? Brand.violet : Brand.muted),
            const SizedBox(width: 8),
            Text(label,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? Brand.violetDeep : Brand.muted)),
          ]),
        ),
      ),
    );
  }
}
