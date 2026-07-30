import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../../../core/constants/app_colors.dart';
import 'auth_widgets.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey   = GlobalKey<FormState>();
  final _nameCtrl  = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  final _pass2Ctrl = TextEditingController();
  bool _obscure1   = true;
  bool _obscure2   = true;
  bool _loading    = false;
  String _channel  = 'phone'; // 'phone' (SMS OTP) or 'email' (email code)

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
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final notifier = ref.read(authProvider.notifier);
      if (_channel == 'email') {
        await notifier.sendEmailOtp(_emailCtrl.text.trim());
      } else {
        await notifier.sendOtp(_phoneCtrl.text.trim());
      }

      if (mounted) {
        // Pass all registration data to OTP screen so it can call register after verify
        context.push('/otp', extra: {
          'name':     _nameCtrl.text.trim(),
          'email':    _emailCtrl.text.trim(),
          'phone':    _phoneCtrl.text.trim(),
          'password': _passCtrl.text.trim(),
          'channel':  _channel,
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppColors.error,
        ));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.dark,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.go('/login'),
        ),
        title: const Row(
          children: [
            Icon(Icons.shopping_bag, color: AppColors.primary, size: 22),
            SizedBox(width: 8),
            Text('Valley Rush',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600)),
          ],
        ),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              const Text('Create account',
                  style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w400,
                      color: AppColors.textDark)),
              const SizedBox(height: 6),
              Text(
                _channel == 'email'
                    ? 'We\'ll email you a code to confirm your account.'
                    : 'We\'ll send an OTP to verify your mobile number.',
                style: const TextStyle(fontSize: 13, color: AppColors.textGrey),
              ),
              const SizedBox(height: 14),
              // ── Verify via selector ─────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: _ChannelChip(
                      label: 'Verify by SMS',
                      icon: Icons.sms_outlined,
                      selected: _channel == 'phone',
                      onTap: () => setState(() => _channel = 'phone'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ChannelChip(
                      label: 'Verify by Email',
                      icon: Icons.alternate_email,
                      selected: _channel == 'email',
                      onTap: () => setState(() => _channel = 'email'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const FieldLabel('Your name'),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: _nameCtrl,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: inputDecoration(hintText: 'First and last name'),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Enter your name' : null,
                      ),
                      const SizedBox(height: 14),
                      FieldLabel(_channel == 'email'
                          ? 'Mobile number (optional)'
                          : 'Mobile number'),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        maxLength: 10,
                        decoration: inputDecoration(hintText: '10-digit number')
                            .copyWith(counterText: ''),
                        validator: (v) {
                          final t = (v ?? '').trim();
                          // Phone is mandatory only when verifying by SMS.
                          if (_channel == 'phone' && t.isEmpty) {
                            return 'Enter mobile number';
                          }
                          if (t.isNotEmpty && !RegExp(r'^[6-9]\d{9}$').hasMatch(t)) {
                            return 'Enter a valid 10-digit number';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      const FieldLabel('Email'),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: inputDecoration(),
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'Enter email';
                          if (!v.contains('@')) return 'Enter valid email';
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      const FieldLabel('Password'),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: _passCtrl,
                        obscureText: _obscure1,
                        textInputAction: TextInputAction.next,
                        decoration: inputDecoration(hintText: 'At least 6 characters')
                            .copyWith(
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscure1
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: AppColors.textGrey,
                              size: 20,
                            ),
                            onPressed: () => setState(() => _obscure1 = !_obscure1),
                          ),
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'Enter password';
                          if (v.length < 6) return 'Min 6 characters';
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      const FieldLabel('Re-enter password'),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: _pass2Ctrl,
                        obscureText: _obscure2,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _sendOtpAndNavigate(),
                        decoration: inputDecoration().copyWith(
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscure2
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: AppColors.textGrey,
                              size: 20,
                            ),
                            onPressed: () => setState(() => _obscure2 = !_obscure2),
                          ),
                        ),
                        validator: (v) => v != _passCtrl.text
                            ? 'Passwords do not match'
                            : null,
                      ),
                      const SizedBox(height: 20),
                      PrimaryButton(
                        label: 'Continue',
                        loading: _loading,
                        onPressed: _sendOtpAndNavigate,
                      ),
                      const SizedBox(height: 14),
                      const Text.rich(
                        TextSpan(
                          style: TextStyle(color: AppColors.textGrey, fontSize: 11),
                          children: [
                            TextSpan(text: 'By continuing you agree to Valley Rush\'s '),
                            TextSpan(
                              text: 'Conditions of Use',
                              style: TextStyle(color: AppColors.blue),
                            ),
                            TextSpan(text: ' and '),
                            TextSpan(
                              text: 'Privacy Notice',
                              style: TextStyle(color: AppColors.blue),
                            ),
                            TextSpan(text: '.'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Already have an account? ',
                      style: TextStyle(color: AppColors.textGrey, fontSize: 13)),
                  GestureDetector(
                    onTap: () => context.go('/login'),
                    child: const Text('Sign in',
                        style: TextStyle(
                            color: AppColors.blue,
                            fontSize: 13,
                            decoration: TextDecoration.underline)),
                  ),
                ],
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChannelChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ChannelChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary.withValues(alpha: 0.14) : Colors.white,
          border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 1.5 : 1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: selected ? AppColors.dark : AppColors.textGrey),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? AppColors.dark : AppColors.textGrey)),
          ],
        ),
      ),
    );
  }
}
