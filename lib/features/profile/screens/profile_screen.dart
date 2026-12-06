import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../address/area_gate.dart';
import '../../address/screens/address_list_screen.dart';
import '../../auth/providers/auth_provider.dart';
import '../../legal/screens/help_contact_screen.dart';
import '../../legal/screens/legal_center_screen.dart';
import '../../notifications/screens/notifications_screen.dart';
import '../../orders/screens/orders_screen.dart';
import '../../support/screens/support_center_screen.dart';
import '../../wishlist/screens/wishlist_screen.dart';
import '../providers/profile_provider.dart';
import 'profile_edit_screen.dart';
import 'settings_screens.dart';

/// "Profile" tab: account header, shortcuts and every account destination.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  void _go(BuildContext context, Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).valueOrNull;
    if (user == null) return _GuestProfile(onGo: (p) => _go(context, p));

    final profile = ref.watch(profileProvider).valueOrNull;
    final name = profile?.name ?? user.name;
    final unread = ref.watch(unreadCountProvider).valueOrNull ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => _go(context, const SettingsScreen()),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(profileProvider);
          ref.invalidate(unreadCountProvider);
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(gradient: Brand.hero, borderRadius: BorderRadius.circular(Brand.radiusLg)),
              child: Row(children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: Colors.white,
                  backgroundImage: profile?.avatarUrl != null && profile!.avatarUrl!.startsWith('http')
                      ? NetworkImage(profile.avatarUrl!) : null,
                  child: profile?.avatarUrl != null && profile!.avatarUrl!.startsWith('http')
                      ? null
                      : Text(name.isNotEmpty ? name[0].toUpperCase() : '?',
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Brand.violetDeep)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                    Text(profile?.email ?? user.email, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Color(0xFFE9D5FF), fontSize: 13)),
                    if (profile?.phone != null && profile!.phone!.isNotEmpty)
                      Text(profile.phone!.startsWith('+') ? profile.phone! : '+91 ${profile.phone}', style: const TextStyle(color: Color(0xFFE9D5FF), fontSize: 13)),
                  ]),
                ),
                IconButton(
                  tooltip: 'Edit profile',
                  onPressed: () => _go(context, const ProfileEditScreen()),
                  icon: const Icon(Icons.edit_outlined, color: Colors.white),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            // Shortcuts
            Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              IconTile(icon: Icons.receipt_long_rounded, label: 'Orders', onTap: () => _go(context, const OrdersScreen())),
              IconTile(icon: Icons.favorite_border_rounded, label: 'Wishlist', onTap: () => _go(context, const AreaGate(child: WishlistScreen()))),
              IconTile(icon: Icons.location_on_outlined, label: 'Addresses', onTap: () => _go(context, const AddressListScreen())),
              IconTile(icon: Icons.notifications_none_rounded, label: 'Alerts', badge: unread,
                  onTap: () => _go(context, const NotificationsScreen())),
            ]),
            const SizedBox(height: 18),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(children: [
                _Item(icon: Icons.support_agent_rounded, title: 'Help & Support', subtitle: 'Chat with us about any order',
                    onTap: () => _go(context, const SupportCenterScreen())),
                const Divider(indent: 64),
                _Item(icon: Icons.call_outlined, title: 'Contact & Grievance Officer',
                    onTap: () => _go(context, HelpContactScreen(onOpenSupportChat: () => _go(context, const SupportCenterScreen())))),
                const Divider(indent: 64),
                _Item(icon: Icons.policy_outlined, title: 'Legal & Policies',
                    onTap: () => _go(context, const LegalCenterScreen())),
                const Divider(indent: 64),
                _Item(icon: Icons.settings_outlined, title: 'Settings', subtitle: 'Notifications, password, account',
                    onTap: () => _go(context, const SettingsScreen())),
              ]),
            ),
            const SizedBox(height: 16),
            AppCard(
              padding: EdgeInsets.zero,
              child: _Item(
                icon: Icons.logout_rounded,
                title: 'Sign out',
                danger: true,
                onTap: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text('Sign out?'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                        TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Sign out')),
                      ],
                    ),
                  );
                  if (ok != true) return;
                  await ref.read(authProvider.notifier).logout();
                  if (context.mounted) context.go('/login');
                },
              ),
            ),
            const SizedBox(height: 24),
            const Center(child: VrLogo(height: 22)),
            const SizedBox(height: 6),
            const Center(
              child: Text('SHOP MORE · LIVE BETTER',
                  style: TextStyle(fontSize: 10.5, letterSpacing: 3, color: Brand.faint, fontWeight: FontWeight.w500)),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _GuestProfile extends StatelessWidget {
  final void Function(Widget) onGo;
  const _GuestProfile({required this.onGo});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          const SizedBox(height: 12),
          const Center(child: VrLogo(height: 34)),
          const SizedBox(height: 24),
          const Text('Sign in to shop, track orders and save your wishlist.',
              textAlign: TextAlign.center, style: TextStyle(color: Brand.inkSoft, fontSize: 15, height: 1.5)),
          const SizedBox(height: 20),
          GradientButton(label: 'Sign in or create account', trailingIcon: Icons.arrow_forward_rounded,
              onPressed: () => context.push('/login')),
          const SizedBox(height: 28),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              _Item(icon: Icons.call_outlined, title: 'Contact us', onTap: () => onGo(const HelpContactScreen())),
              const Divider(indent: 64),
              _Item(icon: Icons.policy_outlined, title: 'Legal & Policies', onTap: () => onGo(const LegalCenterScreen())),
            ]),
          ),
        ]),
      );
}

class _Item extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool danger;
  const _Item({required this.icon, required this.title, this.subtitle, required this.onTap, this.danger = false});

  @override
  Widget build(BuildContext context) => ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        leading: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: danger ? Brand.dangerBg : Brand.lavenderTile,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, size: 20, color: danger ? Brand.danger : Brand.violet),
        ),
        title: Text(title, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500, color: danger ? Brand.danger : Brand.ink)),
        subtitle: subtitle == null ? null : Text(subtitle!, style: const TextStyle(fontSize: 12, color: Brand.muted)),
        trailing: danger ? null : const Icon(Icons.chevron_right_rounded, color: Brand.faint),
      );
}
