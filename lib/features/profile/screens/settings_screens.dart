import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/brand.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_modals.dart';
import '../../../core/widgets/vr_responsive.dart';
import '../../../core/widgets/vr_skeletons.dart';
import '../../auth/providers/auth_provider.dart';
import '../../legal/screens/legal_center_screen.dart';
import '../../legal/screens/legal_document_screen.dart';

String apiMessage(Object e, [String fallback = 'Something went wrong. Try again.']) {
  if (e is DioException && e.response?.data is Map) {
    final m = (e.response!.data as Map)['message'] ?? (e.response!.data as Map)['error'];
    if (m != null) return m.toString();
  }
  if (e is DioException && e.type == DioExceptionType.connectionError) return "You're offline. Check your connection.";
  return fallback;
}

/// Preferences loaded from /api/profile.
class _Prefs {
  final bool orders;
  final bool offers;
  const _Prefs(this.orders, this.offers);
}

final _prefsProvider = FutureProvider.autoDispose<_Prefs>((ref) async {
  final res = await ApiClient.dio.get('/api/profile');
  final j = res.data as Map<String, dynamic>;
  return _Prefs(j['notifyOrders'] != false, j['notifyOffers'] != false);
});

/// App settings: notifications, security, legal, about, account deletion.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.vr;
    final prefs = ref.watch(_prefsProvider);
    final themeMode = ref.watch(themeModeProvider);
    return Scaffold(
      backgroundColor: c.page,
      appBar: AppBar(title: const Text('Settings')),
      body: VrConstrained(
        maxWidth: 680,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const _Heading('Appearance'),
            AppCard(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: c.accentTile,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: c.accentLine),
                      ),
                      child: Icon(
                        themeMode == ThemeMode.dark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                        size: 20,
                        color: c.actionAccent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Theme', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: c.ink)),
                        Text('Gallery White & Deep Obsidian', style: TextStyle(fontSize: 12, color: c.muted)),
                      ]),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  AppearanceGlassPicker(
                    mode: themeMode,
                    onChanged: (m) => ref.read(themeModeProvider.notifier).setMode(m),
                  ),
                ],
              ),
            ),
            const _Heading('Notifications'),
            AppCard(
              padding: EdgeInsets.zero,
              child: prefs.view(
                loading: () => const VrShimmer(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      VrSkeletonBox(width: 180, height: 18, radius: 6),
                      SizedBox(height: 14),
                      VrSkeletonBox(width: 220, height: 18, radius: 6),
                    ]),
                  ),
                ),
                error: (_, _) => ListTile(
                  title: Text("Couldn't load preferences", style: TextStyle(color: c.ink)),
                  trailing: TextButton(onPressed: () => ref.invalidate(_prefsProvider), child: const Text('Retry')),
                ),
                data: (p) => Column(children: [
                  _Toggle(
                    icon: Icons.receipt_long_outlined,
                    title: 'Order updates',
                    subtitle: 'Confirmation, packing, delivery and refunds',
                    value: p.orders,
                    onChanged: (v) => _save(context, ref, {'notifyOrders': v}),
                  ),
                  const Divider(indent: 64),
                  _Toggle(
                    icon: Icons.local_offer_outlined,
                    title: 'Offers & deals',
                    subtitle: 'Coupons, sales and new arrivals',
                    value: p.offers,
                    onChanged: (v) => _save(context, ref, {'notifyOffers': v}),
                  ),
                ]),
              ),
            ),
            const _Heading('Security'),
            AppCard(
              padding: EdgeInsets.zero,
              child: _Row(
                icon: Icons.lock_outline_rounded,
                title: 'Change password',
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChangePasswordScreen())),
              ),
            ),
            const _Heading('Legal'),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(children: [
                _Row(
                  icon: Icons.gavel_rounded,
                  title: 'Terms of Use',
                  onTap: () => _doc(context, 'terms-of-use'),
                ),
                const Divider(indent: 64),
                _Row(
                  icon: Icons.privacy_tip_outlined,
                  title: 'Privacy Policy',
                  onTap: () => _doc(context, 'privacy-policy'),
                ),
                const Divider(indent: 64),
                _Row(
                  icon: Icons.policy_outlined,
                  title: 'All policies',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LegalCenterScreen())),
                ),
              ]),
            ),
            const _Heading('About'),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(children: [
                _Row(icon: Icons.info_outline_rounded, title: 'About Valley Rush', onTap: () => _doc(context, 'about-us')),
                const Divider(indent: 64),
                _Row(
                  icon: Icons.article_outlined,
                  title: 'Open-source licences',
                  onTap: () async {
                    final info = await PackageInfo.fromPlatform();
                    if (!context.mounted) return;
                    showLicensePage(
                      context: context,
                      applicationName: 'Valley Rush',
                      applicationVersion: '${info.version} (${info.buildNumber})',
                      applicationIcon: const Padding(padding: EdgeInsets.all(12), child: VrLogo(height: 36, showWordmark: false)),
                    );
                  },
                ),
                const Divider(indent: 64),
                const _VersionRow(),
              ]),
            ),
            const SizedBox(height: 22),
            AppCard(
              padding: EdgeInsets.zero,
              child: _Row(
                icon: Icons.person_remove_outlined,
                title: 'Delete account',
                danger: true,
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DeleteAccountScreen())),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  static void _doc(BuildContext context, String slug) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => LegalDocumentScreen(slug: slug)));

  Future<void> _save(BuildContext context, WidgetRef ref, Map<String, dynamic> body) async {
    try {
      await ApiClient.dio.patch('/api/profile/preferences', data: body);
      ref.invalidate(_prefsProvider);
    } catch (e) {
      if (context.mounted) showSnack(context, apiMessage(e), error: true);
    }
  }
}

class _Heading extends StatelessWidget {
  final String text;
  const _Heading(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
        child: Text(
          text.toUpperCase(),
          style: TextStyle(fontSize: 11.5, letterSpacing: 1.1, fontWeight: FontWeight.w700, color: context.vr.muted),
        ),
      );
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool danger;
  final Widget? trailing;
  const _Row({required this.icon, required this.title, this.subtitle, this.onTap, this.danger = false, this.trailing});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: danger ? c.dangerBg : c.accentTile,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, size: 20, color: danger ? Brand.danger : c.accent),
      ),
      title: Text(
        title,
        style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500, color: danger ? Brand.danger : c.ink),
      ),
      subtitle: subtitle == null ? null : Text(subtitle!, style: TextStyle(fontSize: 12, color: c.muted)),
      trailing: trailing ?? (onTap == null ? null : Icon(Icons.chevron_right_rounded, color: c.faint)),
    );
  }
}

class _Toggle extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _Toggle({required this.icon, required this.title, required this.subtitle, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => _Row(
        icon: icon,
        title: title,
        subtitle: subtitle,
        trailing: Switch(value: value, onChanged: onChanged),
      );
}

class _VersionRow extends StatelessWidget {
  const _VersionRow();

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (_, s) => _Row(
        icon: Icons.verified_outlined,
        title: 'App version',
        trailing: Text(
          s.hasData ? '${s.data!.version} (${s.data!.buildNumber})' : '—',
          style: TextStyle(color: c.muted, fontSize: 13),
        ),
      ),
    );
  }
}

// ── Change password ───────────────────────────────────────────────────────────

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  bool _show = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ApiClient.dio.post('/api/profile/password',
          data: {'currentPassword': _current.text, 'newPassword': _next.text});
      if (!mounted) return;
      showSnack(context, 'Password changed');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) showSnack(context, apiMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final eye = IconButton(
      icon: Icon(_show ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: c.muted),
      onPressed: () => setState(() => _show = !_show),
    );
    return Scaffold(
      backgroundColor: c.page,
      appBar: AppBar(title: const Text('Change password')),
      body: VrConstrained(
        maxWidth: 540,
        child: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.all(20), children: [
            TextFormField(
              controller: _current,
              obscureText: !_show,
              decoration: InputDecoration(labelText: 'Current password', suffixIcon: eye),
              validator: (v) => (v ?? '').isEmpty ? 'Enter your current password' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _next,
              obscureText: !_show,
              decoration: const InputDecoration(labelText: 'New password', helperText: 'At least 8 characters'),
              validator: (v) => (v ?? '').length < 8 ? 'Use at least 8 characters' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _confirm,
              obscureText: !_show,
              decoration: const InputDecoration(labelText: 'Confirm new password'),
              validator: (v) => v != _next.text ? "Passwords don't match" : null,
            ),
            const SizedBox(height: 24),
            GradientButton(label: 'Update password', loading: _busy, onPressed: _submit),
          ]),
        ),
      ),
    );
  }
}

// ── Delete account ────────────────────────────────────────────────────────────

class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  final _password = TextEditingController();
  bool _understood = false;
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    final ok = await showVrConfirmDialog(
      context: context,
      title: 'Delete your account?',
      message: 'This can\'t be undone. You will be signed out on all devices.',
      cancelLabel: 'Keep account',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    setState(() => _busy = true);
    try {
      await ApiClient.dio.post('/api/profile/delete', data: {'password': _password.text});
      await ref.read(authProvider.notifier).logout();
      if (!mounted) return;
      showSnack(context, 'Your account has been deleted');
      context.go('/login');
    } catch (e) {
      if (mounted) showSnack(context, apiMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Scaffold(
      backgroundColor: c.page,
      appBar: AppBar(title: const Text('Delete account')),
      body: VrConstrained(
        maxWidth: 560,
        child: ListView(padding: const EdgeInsets.all(20), children: [
          const NoticeBox(
            icon: Icons.warning_amber_rounded,
            fg: Brand.danger,
            bg: Brand.dangerBg,
            text: 'Deleting your account permanently removes your profile, saved addresses, cart, wishlist and notification settings.',
          ),
          const SizedBox(height: 16),
          Text('What we keep', style: TextStyle(fontWeight: FontWeight.w700, color: c.ink)),
          const SizedBox(height: 6),
          Text(
            'Records of past orders, invoices and refunds are kept for up to 8 years because tax law requires it. '
            'They\'re no longer linked to your name, email or phone.',
            style: TextStyle(color: c.inkSoft, height: 1.5),
          ),
          const SizedBox(height: 6),
          TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const LegalDocumentScreen(slug: 'account-deletion'))),
            child: const Text('Read the full account-deletion policy'),
          ),
          const SizedBox(height: 10),
          Text(
            'Orders in progress must be delivered or cancelled before you can delete your account.',
            style: TextStyle(color: c.muted, fontSize: 13),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _password,
            obscureText: true,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(labelText: 'Confirm with your password'),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _understood,
            onChanged: (v) => setState(() => _understood = v ?? false),
            title: Text('I understand this is permanent', style: TextStyle(fontSize: 14, color: c.ink)),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Brand.danger, foregroundColor: Colors.white),
            onPressed: (!_understood || _password.text.isEmpty || _busy) ? null : _delete,
            child: _busy
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Delete my account'),
          ),
        ]),
      ),
    );
  }
}
