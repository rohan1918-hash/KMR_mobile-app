import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kmr_marketplace/core/widgets/async_view.dart';
import 'package:kmr_marketplace/features/auth/models/auth_models.dart';
import 'package:kmr_marketplace/features/auth/providers/auth_provider.dart';
import 'package:kmr_marketplace/features/notifications/screens/notifications_screen.dart';
import 'package:kmr_marketplace/features/profile/providers/profile_provider.dart';
import 'package:kmr_marketplace/features/profile/screens/profile_screen.dart';

class _SignedIn extends AuthNotifier {
  @override
  Future<AuthUser?> build() async => const AuthUser(name: 'Asha', email: 'asha@example.com', role: 'CUSTOMER');
}

class _ProfileFails extends ProfileNotifier {
  @override
  Future<ProfileModel> build() async => throw 'Something went wrong on our side. Please try again.';
}

String show(AsyncValue<int> v) => v.view(data: (d) => 'data $d', error: (e, _) => 'error', loading: () => 'loading');

void main() {
  test('screens show the loader while retrying, never the old error', () {
    final failed = AsyncValue<int>.error('boom', StackTrace.empty);
    expect(show(failed), 'error');
    expect(show(const AsyncLoading<int>().copyWithPrevious(failed)), 'loading');
    expect(show(const AsyncLoading<int>()), 'loading');
    // Pull-to-refresh keeps the loaded content on screen.
    expect(show(const AsyncLoading<int>().copyWithPrevious(const AsyncData(3))), 'data 3');
  });

  testWidgets('profile still renders when loading the profile fails', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        authProvider.overrideWith(_SignedIn.new),
        profileProvider.overrideWith(_ProfileFails.new),
        unreadCountProvider.overrideWith((ref) async => 0),
      ],
      child: const MaterialApp(home: ProfileScreen()),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Asha'), findsOneWidget);
    expect(find.text('Orders'), findsOneWidget);
    expect(find.text('Help & Support'), findsOneWidget);
  });
}
