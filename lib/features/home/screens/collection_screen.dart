import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_responsive.dart';
import '../../../core/widgets/vr_skeletons.dart';
import '../../auth/models/home_model.dart';
import '../widgets/product_card.dart';
import '../widgets/product_tiles.dart';

/// Products opened from a banner or a home section's "See all", honoring admin
/// layout templates (`GRID`, `LIST`, `SHOWCASE`, `COMPACT`) on responsive widths.
class CollectionScreen extends StatefulWidget {
  final String path;
  final String title;
  final String? initialLayout;
  const CollectionScreen({super.key, required this.path, required this.title, this.initialLayout});

  factory CollectionScreen.banner(BannerModel b) =>
      CollectionScreen(path: '/api/public/banners/${b.id}/products', title: b.title, initialLayout: b.layout);

  factory CollectionScreen.section(HomeSectionModel s) =>
      CollectionScreen(path: '/api/public/home-sections/${s.id}/products', title: s.title ?? 'Products');

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  final _products = <ProductModel>[];
  final _scroll = ScrollController();
  Map<String, dynamic>? _header;
  int _page = 0;
  bool _last = false;
  bool _loading = false;
  Object? _error;

  String get _layout => (_header?['layout'] as String?) ?? widget.initialLayout ?? 'GRID';

  @override
  void initState() {
    super.initState();
    _load();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 600) _load();
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading || (_last && !reset)) return;
    if (reset) {
      _page = 0;
      _last = false;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await ApiClient.dio.get(widget.path, queryParameters: {'page': _page});
      final data = r.data as Map<String, dynamic>;
      final items = (data['content'] as List? ?? []).map((e) => ProductModel.fromJson(e as Map<String, dynamic>)).toList();
      setState(() {
        if (reset) _products.clear();
        _header = (data['banner'] ?? data['section']) as Map<String, dynamic>?;
        _products.addAll(items);
        _last = data['last'] == true || items.isEmpty;
        _page++;
      });
    } catch (e) {
      setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _open(ProductModel p) => context.push('/product/${p.id}');

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final title = (_header?['title'] as String?) ?? widget.title;
    final subtitle = _header?['subtitle'] as String?;
    final image = _header?['imageUrl'] as String?;
    return Scaffold(
      backgroundColor: c.page,
      appBar: AppBar(title: Text(title)),
      body: _products.isEmpty && _error != null
          ? ErrorView(error: _error!, title: "Couldn't load these products", onRetry: () => _load(reset: true))
          : _products.isEmpty && _loading
              ? const VrProductGridSkeleton(count: 6, cardHeight: kProductCardHeight)
              : _products.isEmpty
                  ? const EmptyState(
                      icon: Icons.inventory_2_outlined,
                      title: 'Nothing here right now',
                      message: 'These products are sold out or no longer listed. Check back soon.')
                  : RefreshIndicator(
                      color: c.accent,
                      onRefresh: () => _load(reset: true),
                      child: CustomScrollView(controller: _scroll, slivers: [
                        if (image != null && image.isNotEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                              child: AspectRatio(
                                aspectRatio: 2.2,
                                child: VrImage(url: image, fit: BoxFit.cover, radius: Brand.radiusLg),
                              ),
                            ),
                          ),
                        if (subtitle != null && subtitle.isNotEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                              child: Text(subtitle, style: TextStyle(color: c.muted, fontSize: 13)),
                            ),
                          ),
                        SliverPadding(padding: const EdgeInsets.fromLTRB(14, 12, 14, 0), sliver: _grid()),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Center(
                              child: _loading
                                  ? CircularProgressIndicator(color: c.accent)
                                  : _error != null
                                      ? TextButton(onPressed: _load, child: const Text("Couldn't load more — tap to retry"))
                                      : const SizedBox.shrink(),
                            ),
                          ),
                        ),
                      ]),
                    ),
    );
  }

  Widget _grid() {
    final n = _products.length;
    Widget tile(int i) => switch (_layout) {
          'LIST' => WideProductCard(product: _products[i], onTap: () => _open(_products[i])),
          'SHOWCASE' => HeroProductCard(product: _products[i], onTap: () => _open(_products[i])),
          'COMPACT' => MiniProductCard(product: _products[i], onTap: () => _open(_products[i])),
          _ => ProductGridCard(product: _products[i], onTap: () => _open(_products[i])),
        };
    return SliverLayoutBuilder(builder: (_, constraints) {
      final w = constraints.crossAxisExtent;
      final (columns, extent) = switch (_layout) {
        'LIST' => (w >= 680 ? 2 : 1, 142.0),
        'SHOWCASE' => (w >= 760 ? 2 : 1, 228.0),
        'COMPACT' => (vrGridColumns(w, min: 3, max: 5), 206.0),
        _ => (vrGridColumns(w), kProductCardHeight),
      };
      return SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          mainAxisExtent: extent,
        ),
        delegate: SliverChildBuilderDelegate((_, i) => tile(i), childCount: n),
      );
    });
  }
}
