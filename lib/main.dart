import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/app_config/app_config.dart';
import 'core/catalog_refresh.dart';
import 'core/network/session_events.dart';
import 'core/theme/brand.dart';
import 'core/theme/theme_provider.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/notifications/services/notification_service.dart';
import 'router/app_router.dart';

/// App-wide snackbars (used for messages that outlive a screen, e.g. sign-out).
final rootMessengerKey = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GestureBinding.instance.resamplingEnabled = true;
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await NotificationService.init(); // FCM (no-op if not configured)
  runApp(const ProviderScope(child: ValleyRushApp()));
}

class ValleyRushApp extends ConsumerStatefulWidget {
  const ValleyRushApp({super.key});

  @override
  ConsumerState<ValleyRushApp> createState() => _ValleyRushAppState();
}

class _ValleyRushAppState extends ConsumerState<ValleyRushApp> with WidgetsBindingObserver {
  StreamSubscription<String>? _sessionSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // The server ended the session (expired, signed out elsewhere, blocked):
    // clear it and go to the login screen with the reason — never leave the
    // user on a screen full of errors.
    _sessionSub = SessionEvents.stream.listen((message) async {
      await ref.read(authProvider.notifier).sessionEnded(message);
      appRouter.go('/login');
      rootMessengerKey.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(authProvider.notifier).refreshSession();
      ref.invalidate(appConfigProvider); // maintenance / forced update
      refreshCatalog(ref); // prices may have changed while away
    }
  }

  @override
  void dispose() {
    _sessionSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp.router(
      title: 'Valley Rush',
      debugShowCheckedModeBanner: false,
      routerConfig: appRouter,
      scaffoldMessengerKey: rootMessengerKey,
      theme: Brand.lightTheme(),
      darkTheme: Brand.darkTheme(),
      themeMode: themeMode,
      // Keep layouts intact at very large accessibility font sizes.
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: mq.textScaler.clamp(maxScaleFactor: 1.3)),
          child: AppGate(child: child ?? const SizedBox.shrink()),
        );
      },
    );
  }
}
