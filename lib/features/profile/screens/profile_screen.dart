import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/brand.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_modals.dart';
import '../../../core/widgets/vr_responsive.dart';
import '../../address/area_gate.dart';
import '../../address/screens/address_list_screen.dart';
import '../../auth/providers/auth_provider.dart';
import '../../checkout/screens/payment_methods_screen.dart';
import '../../legal/screens/help_contact_screen.dart';
import '../../legal/screens/legal_center_screen.dart';
import '../../notifications/screens/notifications_screen.dart';
import '../../orders/screens/orders_screen.dart';
import '../../suite/screens/valley_suite_screens.dart';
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
    final c = context.vr;
    final user = ref.watch(authProvider).valueOrNull;
    if (user == null) {
      return _GuestProfile(
        onGo: (p) => _go(context, p),
        onToggleTheme: () => ref.read(themeModeProvider.notifier).setMode(c.isDark ? ThemeMode.light : ThemeMode.dark),
      );
    }

    final profile = ref.watch(profileProvider).valueOrNull;
    final name = profile?.name ?? user.name;
    final unread = ref.watch(unreadCountProvider).valueOrNull ?? 0;

    return Scaffold(
      backgroundColor: c.page,
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: c.isDark ? 'Switch to Light mode' : 'Switch to Dark mode',
            icon: Icon(c.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
            onPressed: () => ref.read(themeModeProvider.notifier).setMode(c.isDark ? ThemeMode.light : ThemeMode.dark),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => _go(context, const SettingsScreen()),
          ),
        ],
      ),
      body: VrConstrained(
        maxWidth: 680,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(profileProvider);
            ref.invalidate(unreadCountProvider);
          },
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // iOS Gallery / Obsidian account header card
              AppCard(
                radius: 22,
                padding: const EdgeInsets.all(18),
                child: Row(children: [
                  Container(
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: Brand.hero,
                      border: Border.all(color: Brand.saffronLight.withValues(alpha: 0.65), width: 1.5),
                    ),
                    child: CircleAvatar(
                      radius: 27,
                      backgroundColor: Colors.transparent,
                      backgroundImage: profile?.avatarUrl != null && profile!.avatarUrl!.startsWith('http')
                          ? NetworkImage(profile.avatarUrl!)
                          : null,
                      child: profile?.avatarUrl != null && profile!.avatarUrl!.startsWith('http')
                          ? null
                          : Text(
                              name.isNotEmpty ? name[0].toUpperCase() : '?',
                              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Brand.saffronLight),
                            ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: c.ink, fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        profile?.email ?? user.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: c.muted, fontSize: 13),
                      ),
                      if (profile?.phone != null && profile!.phone!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            profile.phone!.startsWith('+') ? profile.phone! : '+91 ${profile.phone}',
                            style: TextStyle(
                              color: c.actionAccent,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ]),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => _go(context, const ProfileEditScreen()),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: c.accentTile,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: c.line.withValues(alpha: 0.8), width: 0.85),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text('Edit', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: c.ink)),
                        const SizedBox(width: 2),
                        Icon(Icons.chevron_right_rounded, size: 16, color: c.muted),
                      ]),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 16),
              AppCard(
                radius: 18,
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(Icons.contrast_rounded, size: 16, color: c.actionAccent),
                    const SizedBox(width: 7),
                    Text('Appearance', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.ink)),
                  ]),
                  const SizedBox(height: 10),
                  AppearanceGlassPicker(
                    mode: ref.watch(themeModeProvider),
                    onChanged: (m) => ref.read(themeModeProvider.notifier).setMode(m),
                  ),
                ]),
              ),
              const SizedBox(height: 20),
              // Shortcuts
              Row(children: [
                Expanded(
                  child: Center(
                    child: IconTile(icon: Icons.receipt_long_rounded, label: 'Orders', onTap: () => _go(context, const OrdersScreen())),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: IconTile(icon: Icons.favorite_border_rounded, label: 'Wishlist', onTap: () => _go(context, const AreaGate(child: WishlistScreen()))),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: IconTile(icon: Icons.location_on_outlined, label: 'Addresses', onTap: () => _go(context, const AddressListScreen())),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: IconTile(
                      icon: Icons.notifications_none_rounded,
                      label: 'Alerts',
                      badge: unread,
                      onTap: () => _go(context, const NotificationsScreen()),
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 20),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(children: [
                  _Item(
                    icon: Icons.payments_outlined,
                    title: 'Payment Methods',
                    subtitle: 'Cash on Delivery & online checkout options',
                    onTap: () => _go(context, const PaymentMethodsScreen()),
                  ),
                  const Divider(indent: 64),
                  _Item(
                    icon: Icons.support_agent_rounded,
                    title: 'Help & Support',
                    subtitle: 'Chat with us about any order',
                    onTap: () => _go(context, const SupportCenterScreen()),
                  ),
                  const Divider(indent: 64),
                  _Item(
                    icon: Icons.call_outlined,
                    title: 'Contact & Grievance Officer',
                    onTap: () => _go(
                      context,
                      HelpContactScreen(onOpenSupportChat: () => _go(context, const SupportCenterScreen())),
                    ),
                  ),
                  const Divider(indent: 64),
                  _Item(
                    icon: Icons.policy_outlined,
                    title: 'Legal & Policies',
                    onTap: () => _go(context, const LegalCenterScreen()),
                  ),
                  const Divider(indent: 64),
                  _Item(
                    icon: Icons.settings_outlined,
                    title: 'Settings',
                    subtitle: 'Appearance, notifications, password, account',
                    onTap: () => _go(context, const SettingsScreen()),
                  ),
                ]),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
                child: Text(
                  'VALLEY RUSH SUITE',
                  style: TextStyle(fontSize: 11.5, letterSpacing: 1.1, fontWeight: FontWeight.w700, color: c.muted),
                ),
              ),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(children: [
                  _Item(
                    icon: Icons.workspace_premium_rounded,
                    title: 'Rush Rewards',
                    subtitle: 'Points and order milestones',
                    badge: 'Soon',
                    onTap: () => _go(context, ValleySuiteComingSoonScreen.rewards()),
                  ),
                  const Divider(indent: 64),
                  _Item(
                    icon: Icons.card_membership_rounded,
                    title: 'Rush Club',
                    subtitle: 'Priority delivery membership',
                    badge: 'Soon',
                    onTap: () => _go(context, ValleySuiteComingSoonScreen.club()),
                  ),
                  const Divider(indent: 64),
                  _Item(
                    icon: Icons.wb_sunny_outlined,
                    title: 'Daily Rush',
                    subtitle: 'Scheduled morning essentials',
                    badge: 'Soon',
                    onTap: () => _go(context, ValleySuiteComingSoonScreen.daily()),
                  ),
                  const Divider(indent: 64),
                  _Item(
                    icon: Icons.auto_awesome_rounded,
                    title: 'Valley AI Assistant',
                    subtitle: 'Smart shopping & meal ideas',
                    badge: 'Soon',
                    onTap: () => _go(context, ValleySuiteComingSoonScreen.assistant()),
                  ),
                ]),
              ),
              const SizedBox(height: 16),
              InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () async {
                  final ok = await showVrConfirmDialog(
                    context: context,
                    title: 'Sign out?',
                    message: 'You can sign back in anytime with your email or mobile number.',
                    confirmLabel: 'Sign out',
                    destructive: true,
                  );
                  if (!ok) return;
                  await ref.read(authProvider.notifier).logout();
                  if (context.mounted) context.go('/login');
                },
                child: Container(
                  height: 50,
                  decoration: BoxDecoration(
                    color: c.dangerBg,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: c.danger.withValues(alpha: 0.25), width: 0.85),
                  ),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.logout_rounded, size: 18, color: c.danger),
                    const SizedBox(width: 8),
                    Text('Sign out', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: c.danger)),
                  ]),
                ),
              ),
              const SizedBox(height: 24),
              const Center(child: VrLogo(height: 22)),
              const SizedBox(height: 6),
              Center(
                child: Text(
                  'SHOP MORE · LIVE BETTER',
                  style: TextStyle(fontSize: 10.5, letterSpacing: 2.6, color: c.faint, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuestProfile extends StatelessWidget {
  final void Function(Widget) onGo;
  final VoidCallback onToggleTheme;
  const _GuestProfile({required this.onGo, required this.onToggleTheme});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Scaffold(
      backgroundColor: c.page,
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: c.isDark ? 'Switch to Light mode' : 'Switch to Dark mode',
            icon: Icon(c.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
            onPressed: onToggleTheme,
          ),
        ],
      ),
      body: VrConstrained(
        maxWidth: 600,
        child: ListView(padding: const EdgeInsets.all(20), children: [
          const SizedBox(height: 12),
          const Center(child: VrLogo(height: 34)),
          const SizedBox(height: 20),
          Text(
            'Sign in to shop, track orders and save your wishlist.',
            textAlign: TextAlign.center,
            style: TextStyle(color: c.inkSoft, fontSize: 15, height: 1.5),
          ),
          const SizedBox(height: 20),
          GradientButton(
            label: 'Sign in or create account',
            trailingIcon: Icons.arrow_forward_rounded,
            onPressed: () => context.push('/login'),
          ),
          const SizedBox(height: 28),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              _Item(
                icon: Icons.payments_outlined,
                title: 'Payment Methods',
                subtitle: 'Cash on Delivery & online checkout options',
                onTap: () => onGo(const PaymentMethodsScreen()),
              ),
              const Divider(indent: 64),
              _Item(icon: Icons.call_outlined, title: 'Contact us', onTap: () => onGo(const HelpContactScreen())),
              const Divider(indent: 64),
              _Item(icon: Icons.policy_outlined, title: 'Legal & Policies', onTap: () => onGo(const LegalCenterScreen())),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? badge;
  final VoidCallback onTap;
  final bool danger;
  const _Item({
    required this.icon,
    required this.title,
    this.subtitle,
    this.badge,
    required this.onTap,
    this.danger = false,
  });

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
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (badge != null) ...[
            StatusPill(label: badge!, fg: c.accentDeep, bg: c.accentTile),
            const SizedBox(width: 6),
          ],
          if (!danger) Icon(Icons.chevron_right_rounded, color: c.faint),
        ],
      ),
    );
  }
}
