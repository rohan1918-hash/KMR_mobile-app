import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kmr_marketplace/features/auth/models/home_model.dart';
import 'package:kmr_marketplace/features/home/widgets/home_sections.dart';
import 'package:kmr_marketplace/features/home/widgets/product_tiles.dart';

ProductModel _p(int i) => ProductModel(
      id: i,
      name: 'Kashmiri Saffron Premium Grade A 1g pack number $i with a long name',
      brandName: 'Valley Brand',
      mrp: 999,
      sellingPrice: 749,
      discountPercent: 25,
      deliveryDays: 1,
      shopName: 'Prime Spot Grocery',
      ratingAvg: 4.5,
      reviewCount: 120,
    );

void main() {
  final products = List.generate(6, _p);
  const banners = [
    BannerModel(id: 1, title: 'Up to 60% off dry fruits this week only', subtitle: 'Limited time'),
    BannerModel(id: 2, title: 'Fresh saffron', subtitle: 'Straight from Pampore'),
  ];
  final categories = List.generate(8, (i) => CategoryModel(id: i, name: 'Category name $i'));

  final cases = <HomeSectionModel>[
    for (final l in ['HERO_CAROUSEL', 'LARGE_CARDS', 'CARDS', 'TALL_CARDS', 'GRID_2', 'GRID_3', 'RANKED_LIST', 'COMPACT_ROW', 'TWO_ROW_SCROLL', 'SOMETHING_NEW'])
      HomeSectionModel(id: 1, kind: 'PRODUCTS', source: 'NEW_ARRIVALS', title: 'Section $l', subtitle: 'Sub',
          layout: l, showSeeAll: true, bgColorHex: '#F3E8FF', products: products),
    for (final l in ['CAROUSEL', 'STACKED', 'SPLIT'])
      HomeSectionModel(id: 2, kind: 'BANNERS', layout: l, banners: banners),
    for (final l in ['CHIPS', 'GRID'])
      HomeSectionModel(id: 3, kind: 'CATEGORIES', title: 'Shop by category', layout: l, categories: categories),
  ];

  for (final s in cases) {
    testWidgets('${s.kind} ${s.layout} draws without layout errors', (tester) async {
      tester.view.physicalSize = const Size(390 * 3, 844 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: HomeSectionView(section: s, onProduct: (_) {}, onBanner: (_) {}, onCategory: (_) {}, onSeeAll: () {}),
          ),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    });
  }

  // The banner / "See all" page uses these tiles at its own sizes.
  for (final (name, width, height) in [('LIST', 362.0, 128.0), ('SHOWCASE', 362.0, 220.0), ('COMPACT', 114.0, 196.0)]) {
    testWidgets('page layout $name tile fits', (tester) async {
      final p = products.first;
      final tile = switch (name) {
        'LIST' => WideProductCard(product: p, onTap: () {}),
        'SHOWCASE' => HeroProductCard(product: p, onTap: () {}),
        _ => MiniProductCard(product: p, onTap: () {}),
      };
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: Center(child: SizedBox(width: width, height: height, child: tile)))));
      expect(tester.takeException(), isNull);
    });
  }
}
