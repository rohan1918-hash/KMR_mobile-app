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
    return Scaffold(
      backgroundColor: Brand.page,
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const AuthHeader(title: 'Welcome back', subtitle: 'Sign in to order from the best shops in the valley.'),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Form(
              key: _formKey,
              child: AutofillGroup(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (_notice != null) ...[
                    NoticeBox(text: _notice!, icon: Icons.lock_clock_outlined, fg: Brand.warning, bg: Brand.warningBg),
                    const SizedBox(height: 14),
                  ],
                  if (_error != null) ...[
                    NoticeBox(text: _error!, icon: Icons.error_outline_rounded, fg: Brand.danger, bg: Brand.dangerBg),
                    const SizedBox(height: 14),
                  ],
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
                  const SizedBox(height: 16),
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
                        icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                            color: Brand.muted, size: 20),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                    validator: (v) => (v == null || v.isEmpty) ? 'Enter your password' : null,
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => context.push('/forgot-password'),
                      child: const Text('Forgot password?', style: TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(height: 6),
                  PrimaryButton(label: 'Sign in', loading: _loading, onPressed: _submit),
                  const SizedBox(height: 22),
                  Row(children: const [
                    Expanded(child: Divider(color: Brand.line)),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text('New to Valley Rush?', style: TextStyle(color: Brand.muted, fontSize: 13)),
                    ),
                    Expanded(child: Divider(color: Brand.line)),
                  ]),
                  const SizedBox(height: 14),
                  OutlinedButton(
                    onPressed: () => context.go('/register'),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Brand.violet, width: 1.4),
                      foregroundColor: Brand.violet,
                      shape: const StadiumBorder(),
                      minimumSize: const Size.fromHeight(50),
                    ),
                    child: const Text('Create an account', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(height: 6),
                  Center(
                    child: TextButton.icon(
                      onPressed: () => context.go('/home'),
                      icon: const Icon(Icons.storefront_outlined, size: 18),
                      label: const Text('Browse as guest'),
                      style: TextButton.styleFrom(foregroundColor: Brand.muted),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text.rich(
                    TextSpan(
                      style: const TextStyle(color: Brand.muted, fontSize: 12, height: 1.5),
                      children: [
                        const TextSpan(text: 'By continuing you agree to our '),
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
