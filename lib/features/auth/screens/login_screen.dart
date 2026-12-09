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

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;
  String? _notice;

  @override
  void initState() {
    super.initState();
    // Why we're here (session expired / signed out elsewhere / blocked).
    final n = ref.read(authProvider.notifier);
    _notice = n.endedMessage;
    n.endedMessage = null;
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // Passwords are used exactly as typed (no trimming).
      await ref.read(authProvider.notifier).login(_emailCtrl.text.trim(), _passCtrl.text);
      if (mounted) context.go('/home');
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
            title: 'Welcome back',
            subtitle: 'Sign in to order groceries & food',
            trailing: GestureDetector(
              onTap: () => context.go('/home'),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
                ),
                child: const Text('Skip', style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
              ),
            ),
          ),
          VrConstrained(
            maxWidth: 500,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            child: Form(
              key: _formKey,
              child: AutofillGroup(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (_notice != null) ...[
                    NoticeBox(text: _notice!, icon: Icons.lock_clock_outlined, fg: c.warning, bg: c.warningBg),
                    const SizedBox(height: 14),
                  ],
                  if (_error != null) ...[
                    NoticeBox(text: _error!, icon: Icons.error_outline_rounded, fg: c.danger, bg: c.dangerBg),
                    const SizedBox(height: 14),
                  ],
                  AppCard(
                    radius: 22,
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      const FieldLabel('Email or mobile number'),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email, AutofillHints.username],
                        autocorrect: false,
                        decoration: inputDecoration(hintText: 'you@example.com or 10-digit number', icon: Icons.person_outline_rounded),
                        validator: (v) {
                          final t = v?.trim() ?? '';
                          if (t.isEmpty) return 'Enter your email or mobile number';
                          final isEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t);
                          final isPhone = RegExp(r'^(\+?91)?[6-9]\d{9}$').hasMatch(t.replaceAll(' ', ''));
                          if (!isEmail && !isPhone) return 'Enter a valid email or 10-digit mobile number';
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      const FieldLabel('Password'),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _passCtrl,
                        obscureText: _obscure,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.password],
                        onFieldSubmitted: (_) => _submit(),
                        decoration: inputDecoration(hintText: 'Your password', icon: Icons.lock_outline_rounded).copyWith(
                          suffixIcon: IconButton(
                            tooltip: _obscure ? 'Show password' : 'Hide password',
                            icon: Icon(
                              _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                              color: c.muted,
                              size: 20,
                            ),
                            onPressed: () => setState(() => _obscure = !_obscure),
                          ),
                        ),
                        validator: (v) => (v == null || v.isEmpty) ? 'Enter your password' : null,
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => context.push('/forgot-password'),
                          child: const Text('Forgot password?', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton(label: 'Sign in', loading: _loading, onPressed: _submit),
                  const SizedBox(height: 20),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text('New to Valley Rush? ', style: TextStyle(color: c.muted, fontSize: 13.5)),
                    GestureDetector(
                      onTap: () => context.go('/register'),
                      child: Text('Create account', style: TextStyle(color: c.actionAccent, fontSize: 13.5, fontWeight: FontWeight.w600)),
                    ),
                  ]),
                  const SizedBox(height: 6),
                  Center(
                    child: TextButton.icon(
                      onPressed: () => context.go('/home'),
                      icon: const Icon(Icons.storefront_outlined, size: 17),
                      label: const Text('Browse as guest'),
                      style: TextButton.styleFrom(foregroundColor: c.muted),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: c.accentSoft,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: c.accentLine),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.visibility_rounded, size: 12, color: c.actionAccent),
                        const SizedBox(width: 5),
                        Text(
                          'TeamGodsEye',
                          style: TextStyle(color: c.inkSoft, fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 0.8),
                        ),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text.rich(
                    TextSpan(
                      style: TextStyle(color: c.muted, fontSize: 12, height: 1.5),
                      children: [
                        const TextSpan(text: 'By continuing you agree to our '),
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
                        const TextSpan(text: '.'),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
