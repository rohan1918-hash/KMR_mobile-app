// After delivery the customer can rate each item, rate the delivery partner and
// buy the order again, all from the order screen.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kmr_marketplace/features/orders/screens/order_detail_screen.dart';

import 'support/fake_app.dart';

void main() {
  testWidgets('a delivered order offers Rate, delivery rating and Buy again', (t) async {
    await setUpApp(t);
    await t.pumpWidget(app(const OrderDetailScreen(orderId: 502)));
    await settle(t);
    expect(t.takeException(), isNull);
    expect(find.text('Rate this item'), findsOneWidget); // the unrated item
    expect(find.text('Edit'), findsOneWidget);           // the item rated 4★
    expect(find.text('How was your delivery?'), findsOneWidget);
    expect(find.text('Delivered by Arjun Kumar'), findsOneWidget);
    await t.scrollUntilVisible(find.text('Buy again'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Buy again'), findsOneWidget);
  });

  testWidgets('rating an item posts the stars and the text', (t) async {
    final server = await setUpApp(t);
    await t.pumpWidget(app(const OrderDetailScreen(orderId: 502)));
    await settle(t);
    await t.ensureVisible(find.text('Rate this item'));
    await t.tap(find.text('Rate this item'));
    await settle(t, rounds: 12);
    expect(find.text('Rate this product'), findsOneWidget);
    // Post is disabled until a star is chosen.
    await t.tap(find.bySemanticsLabel('4 stars'));
    await t.pump();
    expect(find.text('Good'), findsOneWidget);
    await t.enterText(find.byType(TextField).last, 'Gentle on hands');
    await t.tap(find.text('Post review'));
    await settle(t, rounds: 12);
    final body = server.sent['POST /api/products/71/reviews'] as Map;
    expect(body['rating'], 4);
    expect(body['body'], 'Gentle on hands');
  });

  testWidgets('rating the delivery partner posts the stars', (t) async {
    final server = await setUpApp(t);
    await t.pumpWidget(app(const OrderDetailScreen(orderId: 502)));
    await settle(t);
    await t.ensureVisible(find.text('Rate'));
    await t.tap(find.text('Rate'));
    await settle(t, rounds: 12);
    expect(find.text('How was your delivery with Arjun?'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('5 stars'));
    await t.pump();
    await t.tap(find.text('On time'));
    await t.pump();
    await t.tap(find.text('Submit rating'));
    await settle(t, rounds: 12);
    final body = server.sent['POST /api/orders/502/rate-delivery'] as Map;
    expect(body['rating'], 5);
    expect(body['comment'], 'On time');
  });

}
