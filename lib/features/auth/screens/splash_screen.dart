import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/auth_provider.dart';
import '../../onboarding/screens/onboarding_screen.dart';
import '../../../core/theme/brand.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    _ctrl.forward();

    // Navigate after auth state is known
    Future.delayed(const Duration(seconds: 2), _navigate);
  }

  bool _seenOnboarding = true;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _navigate() async {
    final prefs = await SharedPreferences.getInstance();
    _seenOnboarding = prefs.getBool(kOnboardingSeenKey) ?? false;
    if (!mounted) return;

    final authState = ref.read(authProvider);
    if (!authState.isLoading) {
      _route(authState.value);
    } else {
      ref.listenManual(authProvider, (_, next) {
        if (!next.isLoading) _route(next.value);
      });
    }
  }

  void _route(dynamic user) {
    if (!mounted) return;
    if (user != null) {
      context.go('/home'); // logged in — skip onboarding
    } else if (!_seenOnboarding) {
      context.go('/onboarding'); // first launch
    } else {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: Brand.hero),
        child: FadeTransition(
          opacity: _fade,
          child: SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 3),
                Image.asset(
                  'assets/branding/valleyrush_badge.png',
                  width: 250,
                  height: 250,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 20),
                const Spacer(flex: 4),
                const SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 36),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
