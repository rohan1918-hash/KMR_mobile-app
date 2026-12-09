import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/brand.dart';
import '../providers/profile_provider.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_responsive.dart';
import '../../../core/widgets/vr_skeletons.dart';

class ProfileEditScreen extends ConsumerStatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  ConsumerState<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends ConsumerState<ProfileEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  bool _saving = false;
  bool _prefilled = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(profileProvider.notifier).updateProfile(
            name: _name.text.trim(),
            phone: _phone.text.trim(),
          );
      if (mounted) {
        showSnack(context, 'Profile updated');
        Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        showSnack(context, 'Could not update profile. Try again.', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final async = ref.watch(profileProvider);

    return Scaffold(
      backgroundColor: c.page,
      appBar: AppBar(title: const Text('Edit Profile')),
      body: async.view(
        loading: () => const VrListSkeleton(count: 4, itemHeight: 68),
        error: (e, _) => ErrorView(error: e, title: "Couldn't load your profile", onRetry: () => ref.invalidate(profileProvider)),
        data: (p) {
          if (!_prefilled) {
            _name.text = p.name;
            _phone.text = p.phone ?? '';
            _prefilled = true;
          }
          return Form(
            key: _formKey,
            child: VrConstrained(
              maxWidth: 560,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Center(
                    child: Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(
                        gradient: Brand.hero,
                        shape: BoxShape.circle,
                        border: Border.all(color: Brand.saffronLight.withValues(alpha: 0.45), width: 2),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        p.name.isNotEmpty ? p.name[0].toUpperCase() : '?',
                        style: const TextStyle(color: Brand.saffronLight, fontSize: 32, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _field(
                    _name,
                    'Full name',
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  _readonly(c, 'Email', p.email),
                  _field(
                    _phone,
                    'Phone number',
                    keyboard: TextInputType.phone,
                    maxLen: 10,
                    digitsOnly: true,
                    validator: (v) => (v != null && v.isNotEmpty && v.length != 10)
                        ? 'Enter a 10-digit number'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  GradientButton(label: 'Save changes', loading: _saving, onPressed: _save),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _field(
    TextEditingController ctrl,
    String label, {
    TextInputType? keyboard,
    int? maxLen,
    bool digitsOnly = false,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: ctrl,
        keyboardType: keyboard,
        maxLength: maxLen,
        inputFormatters: digitsOnly ? [FilteringTextInputFormatter.digitsOnly] : null,
        decoration: InputDecoration(labelText: label, counterText: ''),
        validator: validator,
      ),
    );
  }

  Widget _readonly(VrColors c, String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextFormField(
          initialValue: value,
          enabled: false,
          decoration: InputDecoration(labelText: label, filled: true, fillColor: c.surface),
        ),
      );
}
