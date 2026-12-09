import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_responsive.dart';

class _SuiteFeature {
  final IconData icon;
  final String title;
  final String detail;
  const _SuiteFeature(this.icon, this.title, this.detail);
}

class _SuiteSpec {
  final String title;
  final IconData heroIcon;
  final String headline;
  final String description;
  final List<_SuiteFeature> planned;

  const _SuiteSpec({
    required this.title,
    required this.heroIcon,
    required this.headline,
    required this.description,
    required this.planned,
  });
}

/// Honest "Coming Soon" preview screens for upcoming Valley Rush Suite modules
/// (Rush Rewards, Rush Club, Daily Rush, and Valley AI Assistant).
class ValleySuiteComingSoonScreen extends StatelessWidget {
  final _SuiteSpec _spec;

  const ValleySuiteComingSoonScreen._(this._spec, {super.key});

  factory ValleySuiteComingSoonScreen.rewards({Key? key}) => ValleySuiteComingSoonScreen._(
        key: key,
        const _SuiteSpec(
          title: 'Rush Rewards',
          heroIcon: Icons.workspace_premium_rounded,
          headline: 'Loyalty points & order milestones',
          description:
              'Rush Rewards is in development and not active yet. Soon you will be able to earn and redeem points directly on eligible Valley Rush orders.',
          planned: [
            _SuiteFeature(
              Icons.stars_rounded,
              'Earn on delivered orders',
              'Collect points automatically once deliveries are completed.',
            ),
            _SuiteFeature(
              Icons.confirmation_number_outlined,
              'Checkout redemption',
              'Apply eligible rewards toward future grocery and marketplace carts.',
            ),
            _SuiteFeature(
              Icons.receipt_long_outlined,
              'Transparent ledger',
              'Track every earned point and expiration window per order.',
            ),
          ],
        ),
      );

  factory ValleySuiteComingSoonScreen.club({Key? key}) => ValleySuiteComingSoonScreen._(
        key: key,
        const _SuiteSpec(
          title: 'Rush Club',
          heroIcon: Icons.card_membership_rounded,
          headline: 'Valley Rush membership benefits',
          description:
              'Rush Club membership plans are launching soon. No subscriptions or recurring charges are active in this release.',
          planned: [
            _SuiteFeature(
              Icons.local_shipping_outlined,
              'Delivery perks',
              'Free or priority delivery thresholds across participating shops.',
            ),
            _SuiteFeature(
              Icons.bolt_rounded,
              'Member-first drops',
              'Early access to seasonal produce and Kashmiri saffron harvests.',
            ),
            _SuiteFeature(
              Icons.support_agent_rounded,
              'Priority assistance',
              'Faster order issue handling when plans go live.',
            ),
          ],
        ),
      );

  factory ValleySuiteComingSoonScreen.daily({Key? key}) => ValleySuiteComingSoonScreen._(
        key: key,
        const _SuiteSpec(
          title: 'Daily Rush',
          heroIcon: Icons.wb_sunny_outlined,
          headline: 'Morning essentials on your schedule',
          description:
              'Daily Rush scheduled milk, bakery and pantry deliveries are coming soon. Today you can continue ordering fresh essentials anytime from Home.',
          planned: [
            _SuiteFeature(
              Icons.calendar_today_outlined,
              'Recurring baskets',
              'Set daily, alternate-day or weekday morning deliveries once active.',
            ),
            _SuiteFeature(
              Icons.pause_circle_outline_rounded,
              'Pause anytime',
              'Skip dates easily whenever you are away from home.',
            ),
            _SuiteFeature(
              Icons.inventory_2_outlined,
              'Fresh local sourcing',
              'Curated staples fulfilled by trusted neighbourhood shops.',
            ),
          ],
        ),
      );

  factory ValleySuiteComingSoonScreen.assistant({Key? key}) => ValleySuiteComingSoonScreen._(
        key: key,
        const _SuiteSpec(
          title: 'Valley AI Assistant',
          heroIcon: Icons.auto_awesome_rounded,
          headline: 'Smart shopping & recipe help',
          description:
              'Valley AI Assistant is preparing to launch. For live order issues today, please use Help & Support in Profile.',
          planned: [
            _SuiteFeature(
              Icons.search_rounded,
              'Natural product discovery',
              'Ask for pantry ingredients or compare shops across the valley.',
            ),
            _SuiteFeature(
              Icons.restaurant_menu_rounded,
              'Meal & basket ideas',
              'Turn everyday meal plans into ready-to-review shopping lists.',
            ),
            _SuiteFeature(
              Icons.help_outline_rounded,
              'Order guidance',
              'Quick answers on delivery areas, returns and order policies.',
            ),
          ],
        ),
      );

  void _back(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    GoRouter.maybeOf(context)?.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Scaffold(
      backgroundColor: c.page,
      appBar: AppBar(title: Text(_spec.title)),
      body: VrConstrained(
        maxWidth: 640,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: Brand.hero,
                borderRadius: BorderRadius.circular(Brand.radiusLg),
                border: Border.all(color: Brand.saffronLight.withValues(alpha: 0.25)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: Brand.saffron.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Brand.saffronLight.withValues(alpha: 0.45)),
                        ),
                        child: Icon(_spec.heroIcon, color: Brand.saffronLight, size: 28),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                        decoration: BoxDecoration(
                          color: Brand.saffronLight.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Brand.saffronLight.withValues(alpha: 0.45)),
                        ),
                        child: const Text(
                          'COMING SOON',
                          style: TextStyle(
                            color: Brand.saffronLight,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    _spec.headline,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _spec.description,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 13.5,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'WHAT TO EXPECT',
              style: TextStyle(
                fontSize: 11.5,
                letterSpacing: 1.1,
                fontWeight: FontWeight.w700,
                color: c.muted,
              ),
            ),
            const SizedBox(height: 10),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  for (var i = 0; i < _spec.planned.length; i++) ...[
                    if (i > 0) const Divider(indent: 66),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: c.accentTile,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: c.accentLine),
                        ),
                        child: Icon(_spec.planned[i].icon, color: c.accent, size: 20),
                      ),
                      title: Text(
                        _spec.planned[i].title,
                        style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: c.ink),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          _spec.planned[i].detail,
                          style: TextStyle(fontSize: 12.5, color: c.muted, height: 1.4),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            NoticeBox(
              icon: Icons.upcoming_outlined,
              fg: c.accentDeep,
              bg: c.accentSoft,
              text: 'No account setup or payment is required right now — this preview shows what is coming in a future update.',
            ),
            const SizedBox(height: 22),
            GradientButton(
              label: 'Continue shopping',
              onPressed: () => _back(context),
            ),
          ],
        ),
      ),
    );
  }
}
