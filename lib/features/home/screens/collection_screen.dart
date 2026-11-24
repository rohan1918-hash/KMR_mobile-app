import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../auth/models/home_model.dart';
import '../widgets/product_card.dart';
import '../widgets/product_tiles.dart';

/// The products a banner opens, or a home section's "See all" — chosen by the
/// admin, drawn in the page layout they picked (GRID, LIST, SHOWCASE, COMPACT).
class CollectionScreen extends StatefulWidget {
  /// e.g. /api/public/banners/3/products or /api/public/home-sections/5/products
  final String path;
  final String title;
  final String? initialLayout;
  const CollectionScreen({super.key, required this.path, required this.title, this.initialLayout});

  /// Banner tap.
  factory CollectionScreen.banner(BannerModel b) =>
      CollectionScreen(path: '/api/public/banners/${b.id}/products', title: b.title, initialLayout: b.layout);

  /// "See all" on a home section.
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
    final title = (_header?['title'] as String?) ?? widget.title;
    final subtitle = _header?['subtitle'] as String?;
    final image = _header?['imageUrl'] as String?;
    return Scaffold(
      backgroundColor: Brand.page,
      appBar: AppBar(title: Text(title)),
      body: _products.isEmpty && _error != null
          ? ErrorView(error: _error!, title: "Couldn't load these products", onRetry: () => _load(reset: true))
          : _products.isEmpty && _loading
              ? const Center(child: CircularProgressIndicator())
              : _products.isEmpty
                  ? const EmptyState(
                      icon: Icons.inventory_2_outlined,
                      title: 'Nothing here right now',
                      message: 'These products are sold out or no longer listed. Check back soon.')
                  : RefreshIndicator(
                      onRefresh: () => _load(reset: true),
                      child: CustomScrollView(controller: _scroll, slivers: [
                        if (image != null && image.isNotEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(Brand.radiusLg),
                                child: AspectRatio(
                                  aspectRatio: 2.2,
                                  child: CachedNetworkImage(imageUrl: image, fit: BoxFit.cover,
                                      errorWidget: (_, _, _) => const SizedBox()),
                                ),
                              ),
                            ),
                          ),
                        if (subtitle != null && subtitle.isNotEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                              child: Text(subtitle, style: const TextStyle(color: Brand.muted, fontSize: 13)),
                            ),
                          ),
                        SliverPadding(padding: const EdgeInsets.fromLTRB(14, 12, 14, 0), sliver: _grid()),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Center(
                              child: _loading
                                  ? const CircularProgressIndicator()
                                  : _error != null
                                      ? TextButton(onPressed: _load, child: const Text('Couldn\'t load more — tap to retry'))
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
    final (columns, extent) = switch (_layout) {
      'LIST' => (1, 128.0),
      'SHOWCASE' => (1, 220.0),
      'COMPACT' => (3, 196.0),
      _ => (2, kProductCardHeight),
    };
    return SliverGrid(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns, mainAxisSpacing: 10, crossAxisSpacing: 10, mainAxisExtent: extent),
      delegate: SliverChildBuilderDelegate((_, i) => tile(i), childCount: n),
    );
  }
}
