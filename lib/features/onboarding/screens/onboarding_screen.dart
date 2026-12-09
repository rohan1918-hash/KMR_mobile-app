import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/pixel_buddies.dart';
import '../../../core/widgets/vr_responsive.dart';

/// Onboarding key — read on the splash screen to decide whether to show this.
const kOnboardingSeenKey = 'onboarding_seen';

class _Slide {
  final PixelBuddyKind buddy;
  final String title;
  final String body;
  const _Slide(this.buddy, this.title, this.body);
}

const _slides = [
  _Slide(
    PixelBuddyKind.cartBuddy,
    'Many sellers, one app',
    'Every product is offered by multiple shops. Compare prices and pick the seller you trust.',
  ),
  _Slide(
    PixelBuddyKind.searchBuddy,
    'Find it fast',
    'Search across everything and filter by brand, price, rating and discount. Grab the daily deals.',
  ),
  _Slide(
    PixelBuddyKind.scooterBuddy,
    'Order & track with ease',
    'Pay by UPI, card or cash on delivery, then track every order from placed to delivered.',
  ),
];

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kOnboardingSeenKey, true);
    if (mounted) context.go('/login');
  }

  void _next() {
    if (_page == _slides.length - 1) {
      _finish();
    } else {
      _controller.nextPage(
          duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final isLast = _page == _slides.length - 1;
    return Scaffold(
      backgroundColor: c.page,
      body: AmbientMeshBackdrop(
        style: AmbientMeshStyle.groceryGlow,
        child: SafeArea(
          child: VrConstrained(
            maxWidth: 540,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 12, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const VrLogo(height: 24),
                      TextButton(
                        onPressed: _finish,
                        child: Text(
                          'Skip',
                          style: TextStyle(color: c.muted, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: _slides.length,
                    onPageChanged: (i) => setState(() => _page = i),
                    itemBuilder: (_, i) {
                      final s = _slides[i];
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 138,
                              height: 138,
                              decoration: BoxDecoration(
                                color: c.accentSoft,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: c.isDark ? Colors.white.withValues(alpha: 0.14) : Colors.white.withValues(alpha: 0.85),
                                  width: 1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: (c.isDark ? Colors.black : Brand.ink).withValues(alpha: c.isDark ? 0.30 : 0.08),
                                    blurRadius: 18,
                                    offset: const Offset(0, 7),
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: PixelBuddyView(kind: s.buddy, size: 84),
                            ),
                            const SizedBox(height: 38),
                            Text(
                              s.title,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: c.ink,
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              s.body,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: c.muted,
                                fontSize: 15,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                SmoothPageIndicator(
                  controller: _controller,
                  count: _slides.length,
                  effect: ExpandingDotsEffect(
                    activeDotColor: c.accent,
                    dotColor: c.line,
                    dotHeight: 8,
                    dotWidth: 8,
                    expansionFactor: 2.8,
                  ),
                ),
                const SizedBox(height: 28),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: GradientButton(
                    label: isLast ? 'Get Started' : 'Next',
                    onPressed: _next,
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
