import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/brand.dart';
import '../providers/profile_provider.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/brand_widgets.dart';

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
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Profile updated')));
        Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Could not update profile. Try again.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(profileProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Edit Profile',
            style: TextStyle(color: AppColors.textDark, fontSize: 18)),
      ),
      body: async.view(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
        error: (e, _) => ErrorView(error: e, title: "Couldn't load your profile", onRetry: () => ref.invalidate(profileProvider)),
        data: (p) {
          if (!_prefilled) {
            _name.text = p.name;
            _phone.text = p.phone ?? '';
            _prefilled = true;
          }
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Center(
                  child: CircleAvatar(
                    radius: 40,
                    backgroundColor: Brand.lavenderTile,
                    child: Text(
                      p.name.isNotEmpty ? p.name[0].toUpperCase() : '?',
                      style: const TextStyle(
                          color: AppColors.primary, fontSize: 32, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                _field(_name, 'Full name',
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null),
                _readonly('Email', p.email),
                _field(_phone, 'Phone number',
                    keyboard: TextInputType.phone, maxLen: 10, digitsOnly: true,
                    validator: (v) => (v != null && v.isNotEmpty && v.length != 10)
                        ? 'Enter a 10-digit number'
                        : null),
                const SizedBox(height: 12),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 20, height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                        : const Text('Save changes',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _field(TextEditingController c, String label,
      {TextInputType? keyboard,
      int? maxLen,
      bool digitsOnly = false,
      String? Function(String?)? validator}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: c,
        keyboardType: keyboard,
        maxLength: maxLen,
        inputFormatters: digitsOnly ? [FilteringTextInputFormatter.digitsOnly] : null,
        decoration: InputDecoration(
            labelText: label, counterText: '', filled: true, fillColor: Colors.white),
        validator: validator,
      ),
    );
  }

  Widget _readonly(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextFormField(
          initialValue: value,
          enabled: false,
          decoration: InputDecoration(
              labelText: label, filled: true, fillColor: AppColors.fill),
        ),
      );
}
