// Sign-up asks only for the SMS code; the email is taken as typed.
//
// The first-code bug: Android reads the SMS by itself a second or two after it
// arrives, and Firebase uses the code up. Before the fix, that result could be
// dropped (the replaced screen cleared the new screen's listener), so typing the
// same code then said "expired" and only a resent code worked.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kmr_marketplace/core/auth/phone_otp.dart';
import 'package:kmr_marketplace/core/theme/brand.dart';
import 'package:kmr_marketplace/features/auth/screens/otp_screen.dart';

import 'support/fake_app.dart';

const _reg = {
  'name': 'Asha Bhat',
  'email': 'asha@example.com',
  'phone': '9906123456',
  'password': 'password123',
  'acceptTerms': 'true',
};

const _registered = {
  '/api/auth/register': {'token': 't', 'name': 'Asha Bhat', 'email': 'asha@example.com', 'role': 'CUSTOMER'},
};

Widget _otpApp() => ProviderScope(
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: Brand.theme(),
        routerConfig: GoRouter(routes: [
          GoRoute(path: '/', builder: (_, _) => const OtpScreen(regData: _reg)),
          GoRoute(path: '/home', builder: (_, _) => const Scaffold(body: Text('HOME'))),
        ]),
      ),
    );

void main() {
  setUp(PhoneOtp.debugReset);

  test('a screen that closes leaves the newer screen listening', () {
    final heard = <String>[];
    void oldScreen(String t) => heard.add('old $t');
    void newScreen(String t) => heard.add('new $t');
    PhoneOtp.listen(oldScreen);
    PhoneOtp.listen(newScreen);   // the new screen opens first…
    PhoneOtp.unlisten(oldScreen); // …then the old one closes
    PhoneOtp.debugAutoVerified('tok');
    expect(heard, ['new tok']);
  });

  test('typing the code after Android verified it uses that result', () async {
    PhoneOtp.debugAutoVerified('tok');
    expect(await PhoneOtp.confirm('123456'), 'tok'); // no second (expired) Firebase check
  });

  testWidgets('typing the first code works even if the auto-read was missed', (t) async {
    final server = await setUpApp(t, signedIn: false, overrides: _registered);
    await t.pumpWidget(_otpApp());
    await settle(t, rounds: 4);
    expect(find.text('Verify your mobile'), findsOneWidget);
    expect(find.textContaining('XXXXXX3456'), findsOneWidget);
    // Android reads the SMS, but nobody is listening any more.
    PhoneOtp.listen((_) {});
    PhoneOtp.debugAutoVerified('tok');
    // The customer types the code from the SMS.
    for (var i = 0; i < 6; i++) {
      await t.enterText(find.byType(TextField).at(i), '${i + 1}');
    }
    await settle(t, rounds: 8);
    expect(server.sent['POST /api/auth/verify-phone'], {'idToken': 'tok'});
    final body = server.sent['POST /api/auth/register'] as Map;
    expect(body['email'], 'asha@example.com');
    expect(body['phone'], '9906123456');
    expect(find.text('HOME'), findsOneWidget);
    expect(server.log.where((l) => l.contains('email-otp')), isEmpty);
  });

  testWidgets('if Android verified the number before the screen opened, the account is created at once', (t) async {
    final server = await setUpApp(t, signedIn: false, overrides: _registered);
    PhoneOtp.debugAutoVerified('early');
    await t.pumpWidget(_otpApp());
    await settle(t, rounds: 8);
    expect(server.sent['POST /api/auth/verify-phone'], {'idToken': 'early'});
    expect(server.sent.containsKey('POST /api/auth/register'), isTrue);
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('an auto-read while the screen is open finishes sign-up without typing', (t) async {
    final server = await setUpApp(t, signedIn: false, overrides: _registered);
    await t.pumpWidget(_otpApp());
    await settle(t, rounds: 4);
    PhoneOtp.debugAutoVerified('later');
    await settle(t, rounds: 8);
    expect(server.sent['POST /api/auth/verify-phone'], {'idToken': 'later'});
    expect(find.text('HOME'), findsOneWidget);
  });
}
