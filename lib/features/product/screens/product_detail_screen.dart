import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/auth/auth_guard.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/brand.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_modals.dart';
import '../../../core/widgets/vr_skeletons.dart';
import '../../auth/models/home_model.dart';
import '../../cart/providers/cart_provider.dart';
import '../../home/widgets/product_card.dart';
import '../../reviews/rating_sheets.dart';
import '../models/product_detail_model.dart';
import '../providers/product_provider.dart';

final _rupee = NumberFormat('#,##,##0', 'en_IN');

class ProductDetailScreen extends ConsumerStatefulWidget {
  final int productId;
  const ProductDetailScreen({super.key, required this.productId});

  @override
  ConsumerState<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  int _imageIndex = 0;
  int _sellerIndex = 0;
  bool _addingToCart = false;
  late final PageController _pageController = PageController();
  final _reviewsKey = GlobalKey();

  void _scrollToReviews() {
    final ctx = _reviewsKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic);
    }
  }

  Future<void> _writeReview(ProductDetailModel detail) async {
    final saved = await showReviewSheet(
      context,
      productId: detail.id,
      productName: detail.name,
      imageUrl: detail.imageUrl,
      existing: detail.myReview,
    );
    if (saved) ref.invalidate(productDetailProvider(widget.productId));
  }

  @override
  void initState() {
    super.initState();
    ApiClient.dio.post('${ApiConstants.products}/${widget.productId}/view').ignore();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _toggleWishlist(int productId, bool wasWishlisted) async {
    if (!requireAuth(context, ref, action: 'save items to your wishlist')) return;
    try {
      final nowWishlisted = await ref.read(wishlistProvider.notifier).toggle(productId);
      if (mounted) {
        showSnack(context, nowWishlisted ? 'Added to wishlist' : 'Removed from wishlist');
      }
    } catch (_) {
      if (mounted) showSnack(context, 'Could not update wishlist. Try again.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final detailAsync = ref.watch(productDetailProvider(widget.productId));
    final isWishlisted = ref.watch(wishlistIdsProvider).contains(widget.productId);

    return Scaffold(
      backgroundColor: c.page,
      body: detailAsync.view(
        loading: () => const SafeArea(child: VrDetailSkeleton()),
        error: (e, _) => _DetailError(
          error: e,
          onRetry: () => ref.read(productDetailProvider(widget.productId).notifier).refresh(),
        ),
        data: (detail) => Stack(
          children: [
            CustomScrollView(
              slivers: [
                _ImageGalleryAppBar(
                  detail: detail,
                  imageIndex: _imageIndex,
                  isWishlisted: isWishlisted,
                  pageController: _pageController,
                  onImageChanged: (i) => setState(() => _imageIndex = i),
                  onWishlistTap: () => _toggleWishlist(detail.id, isWishlisted),
                ),
                SliverToBoxAdapter(child: _NameSection(detail: detail, onRatingTap: _scrollToReviews)),
                SliverToBoxAdapter(child: _PriceSection(detail: detail, selectedSellerIndex: _sellerIndex)),
                SliverToBoxAdapter(
                  child: _SellerCard(
                    detail: detail,
                    selectedIndex: _sellerIndex,
                    onSellerSelected: (i) => setState(() => _sellerIndex = i),
                  ),
                ),
                if (detail.description != null && detail.description!.isNotEmpty)
                  SliverToBoxAdapter(child: _DescriptionSection(description: detail.description!)),
                if (detail.specifications.isNotEmpty)
                  SliverToBoxAdapter(child: _SpecificationsTable(specs: detail.specifications)),
                SliverToBoxAdapter(child: _ReviewsSection(key: _reviewsKey, detail: detail, onWrite: () => _writeReview(detail))),
                if (detail.related.isNotEmpty) SliverToBoxAdapter(child: _RelatedProducts(products: detail.related)),
                const SliverToBoxAdapter(child: SizedBox(height: 158)),
              ],
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _StickyCartBar(
                detail: detail,
                sellerIndex: _sellerIndex,
                adding: _addingToCart,
                onAddToCart: () => _addToCart(detail),
                onBuyNow: () => _buyNow(detail),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _buyNow(ProductDetailModel detail) async {
    if (!requireAuth(context, ref, action: 'buy this item')) return;
    setState(() => _addingToCart = true);
    try {
      final seller = detail.allSellers[_sellerIndex];
      await ref.read(cartProvider.notifier).addToCart(seller.shopProductId);
      if (mounted) context.push('/cart');
    } catch (e) {
      if (mounted) showSnack(context, apiMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _addingToCart = false);
    }
  }

  Future<bool> _addToCart(ProductDetailModel detail) async {
    if (!requireAuth(context, ref, action: 'add items to your cart')) return false;
    setState(() => _addingToCart = true);
    try {
      final seller = detail.allSellers[_sellerIndex];
      await ref.read(cartProvider.notifier).addToCart(seller.shopProductId);
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: const Text('Added to cart'),
              action: SnackBarAction(
                label: 'View Cart',
                textColor: Brand.saffronBright,
                onPressed: () => context.push('/cart'),
              ),
            ),
          );
      }
      return true;
    } catch (e) {
      if (mounted) showSnack(context, apiMessage(e), error: true);
      return false;
    } finally {
      if (mounted) setState(() => _addingToCart = false);
    }
  }
}

class _ImageGalleryAppBar extends StatelessWidget {
  final ProductDetailModel detail;
  final int imageIndex;
  final bool isWishlisted;
  final PageController pageController;
  final ValueChanged<int> onImageChanged;
  final VoidCallback onWishlistTap;

  const _ImageGalleryAppBar({
    required this.detail,
    required this.imageIndex,
    required this.isWishlisted,
    required this.pageController,
    required this.onImageChanged,
    required this.onWishlistTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final allImages = [if (detail.imageUrl != null) detail.imageUrl!, ...detail.galleryImages];

    return SliverAppBar(
      expandedHeight: allImages.length > 1 ? 380 : 300,
      pinned: true,
      stretch: true,
      backgroundColor: c.card,
      foregroundColor: c.ink,
      elevation: 0,
      automaticallyImplyLeading: false,
      leading: Padding(
        padding: const EdgeInsets.all(8),
        child: _RoundIconButton(
          tooltip: 'Back',
          icon: Icons.arrow_back_rounded,
          onTap: () => Navigator.pop(context),
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.fromLTRB(0, 8, 10, 8),
          child: _RoundIconButton(
            tooltip: isWishlisted ? 'Remove from wishlist' : 'Add to wishlist',
            icon: isWishlisted ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            color: isWishlisted ? Brand.deal : c.ink,
            onTap: onWishlistTap,
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        stretchModes: const [StretchMode.zoomBackground],
        background: allImages.isEmpty
            ? const _EmptyImagePlaceholder()
            : _GalleryView(
                images: allImages,
                imageIndex: imageIndex,
                pageController: pageController,
                onPageChanged: onImageChanged,
                onThumbnailTap: (i) {
                  onImageChanged(i);
                  pageController.animateToPage(i, duration: const Duration(milliseconds: 280), curve: Curves.easeInOut);
                },
                onTap: () => _openFullscreen(context, allImages, imageIndex),
              ),
      ),
    );
  }

  void _openFullscreen(BuildContext context, List<String> images, int initial) {
    Navigator.push(
      context,
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black,
        pageBuilder: (_, animation, _) => FadeTransition(
          opacity: animation,
          child: _FullscreenGallery(images: images, initialIndex: initial),
        ),
      ),
    );
  }
}

class _GalleryView extends StatelessWidget {
  final List<String> images;
  final int imageIndex;
  final PageController pageController;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int> onThumbnailTap;
  final VoidCallback onTap;

  const _GalleryView({
    required this.images,
    required this.imageIndex,
    required this.pageController,
    required this.onPageChanged,
    required this.onThumbnailTap,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final hasThumbs = images.length > 1;
    return Container(
      color: c.card,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            bottom: hasThumbs ? 74 : 0,
            child: GestureDetector(
              onTap: onTap,
              child: Container(
                margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                decoration: BoxDecoration(
                  color: c.studioWell,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: c.line.withValues(alpha: 0.75), width: 0.85),
                ),
                child: PageView.builder(
                  controller: pageController,
                  itemCount: images.length,
                  onPageChanged: onPageChanged,
                  itemBuilder: (_, i) => Padding(
                    padding: const EdgeInsets.all(22),
                    child: CachedNetworkImage(
                      imageUrl: images[i],
                      fit: BoxFit.contain,
                      placeholder: (_, _) => Center(child: CircularProgressIndicator(strokeWidth: 1.5, color: c.actionAccent)),
                      errorWidget: (_, _, _) => Center(child: Icon(Icons.image_outlined, size: 60, color: c.faint)),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            right: 22,
            bottom: hasThumbs ? 88 : 18,
            child: LiquidGlassSurface(
              capsule: true,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.zoom_in_rounded, size: 15, color: c.ink),
                const SizedBox(width: 4),
                Text('Tap to zoom', style: TextStyle(color: c.ink, fontSize: 11, fontWeight: FontWeight.w600)),
              ]),
            ),
          ),
          if (images.length > 1)
            Positioned(
              top: 58,
              right: 22,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xD912141B),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text('${imageIndex + 1} / ${images.length}',
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            ),
          if (hasThumbs)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                height: 72,
                decoration: BoxDecoration(color: c.card, border: Border(top: BorderSide(color: c.line))),
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  itemCount: images.length,
                  itemBuilder: (_, i) => GestureDetector(
                    onTap: () => onThumbnailTap(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 52,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        color: c.studioWell,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: i == imageIndex ? c.actionAccent : c.line, width: i == imageIndex ? 2 : 0.85),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(9),
                        child: CachedNetworkImage(
                          imageUrl: images[i],
                          fit: BoxFit.contain,
                          placeholder: (_, _) => Container(color: c.studioWell),
                          errorWidget: (_, _, _) => Container(color: c.studioWell),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _EmptyImagePlaceholder extends StatelessWidget {
  const _EmptyImagePlaceholder();
  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Container(
      color: c.surface,
      child: Center(child: Icon(Icons.shopping_bag_outlined, size: 72, color: c.faint)),
    );
  }
}

class _FullscreenGallery extends StatefulWidget {
  final List<String> images;
  final int initialIndex;
  const _FullscreenGallery({required this.images, required this.initialIndex});

  @override
  State<_FullscreenGallery> createState() => _FullscreenGalleryState();
}

class _FullscreenGalleryState extends State<_FullscreenGallery> {
  late int _current = widget.initialIndex;
  late final PageController _ctrl = PageController(initialPage: widget.initialIndex);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Brand.obsidian,
      body: Stack(
        children: [
          PageView.builder(
            controller: _ctrl,
            itemCount: widget.images.length,
            onPageChanged: (i) => setState(() => _current = i),
            itemBuilder: (_, i) => InteractiveViewer(
              minScale: 0.8,
              maxScale: 4,
              child: Center(
                child: CachedNetworkImage(
                  imageUrl: widget.images[i],
                  fit: BoxFit.contain,
                  placeholder: (_, _) => const Center(child: CircularProgressIndicator(strokeWidth: 1.5, color: Brand.saffronBright)),
                  errorWidget: (_, _, _) => const Icon(Icons.image_outlined, size: 80, color: Colors.white30),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(children: [
                IconButton(icon: const Icon(Icons.close, color: Colors.white), onPressed: () => Navigator.pop(context)),
                const Spacer(),
                if (widget.images.length > 1)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(20)),
                    child: Text('${_current + 1} / ${widget.images.length}',
                        style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                  ),
              ]),
            ),
          ),
          if (widget.images.length > 1)
            Positioned(
              bottom: MediaQuery.paddingOf(context).bottom + 76,
              left: 0,
              right: 0,
              child: Center(
                child: Text('Swipe  ·  Pinch to zoom', style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 11)),
              ),
            ),
          if (widget.images.length > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                child: Container(
                  height: 64,
                  color: Colors.black.withValues(alpha: 0.65),
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    itemCount: widget.images.length,
                    itemBuilder: (_, i) => GestureDetector(
                      onTap: () => _ctrl.animateToPage(i, duration: const Duration(milliseconds: 250), curve: Curves.easeInOut),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 46,
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: i == _current ? Brand.saffronBright : Colors.white.withValues(alpha: 0.3),
                            width: i == _current ? 2 : 1,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: CachedNetworkImage(imageUrl: widget.images[i], fit: BoxFit.cover, placeholder: (_, _) => Container(color: Colors.grey.shade800)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _NameSection extends StatelessWidget {
  final ProductDetailModel detail;
  final VoidCallback onRatingTap;
  const _NameSection({required this.detail, required this.onRatingTap});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Container(
      color: c.card,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (detail.brandName != null || detail.categoryName != null)
          Text(
            [if (detail.brandName != null) detail.brandName!, if (detail.categoryName != null) detail.categoryName!].join(' › '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, color: c.muted, fontWeight: FontWeight.w500),
          ),
        const SizedBox(height: 4),
        Text(detail.name, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: c.ink, height: 1.28, letterSpacing: -0.2)),
        const SizedBox(height: 8),
        if (detail.reviewCount > 0)
          GestureDetector(
            onTap: onRatingTap,
            child: Row(children: [
              _StarBar(rating: detail.ratingAvg, size: 15),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  '${detail.ratingAvg.toStringAsFixed(1)} (${detail.reviewCount} ratings)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, color: c.accentDeep, fontWeight: FontWeight.w600),
                ),
              ),
            ]),
          )
        else
          Text('No reviews yet', style: TextStyle(fontSize: 12, color: c.muted)),
        const SizedBox(height: 12),
        const Divider(height: 1),
      ]),
    );
  }
}

class _PriceSection extends StatelessWidget {
  final ProductDetailModel detail;
  final int selectedSellerIndex;
  const _PriceSection({required this.detail, required this.selectedSellerIndex});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final seller = detail.allSellers.isNotEmpty ? detail.allSellers[selectedSellerIndex] : null;
    final price = seller?.sellingPrice ?? detail.sellingPrice;
    final mrp = seller?.mrp ?? detail.mrp;
    final discount = seller?.discountPercent ?? detail.discountPercent;
    final savings = mrp - price;

    return Container(
      color: c.card,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 10,
          runSpacing: 2,
          children: [
            Text('₹${_rupee.format(price.round())}',
                style: TextStyle(fontSize: 27, fontWeight: FontWeight.w700, color: c.ink, height: 1.1, letterSpacing: -0.4)),
            if (discount > 0) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text.rich(
                  TextSpan(children: [
                    TextSpan(text: 'MRP ', style: TextStyle(color: c.faint)),
                    TextSpan(
                      text: '₹${_rupee.format(mrp.round())}',
                      style: TextStyle(color: c.faint, decoration: TextDecoration.lineThrough, decorationColor: c.faint),
                    ),
                  ]),
                  style: const TextStyle(fontSize: 14),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(bottom: 3),
                child: Text('Inclusive offer', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Brand.success)),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Row(children: [
          if (discount > 0) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(color: c.successBg, borderRadius: BorderRadius.circular(8)),
              child: Text('Save $discount% · ₹${_rupee.format(savings.round())}',
                  style: const TextStyle(fontSize: 12, color: Brand.success, fontWeight: FontWeight.w600)),
            ),
            const SizedBox(width: 8),
          ],
          Text('Inclusive of all taxes', style: TextStyle(fontSize: 11.5, color: c.muted)),
        ]),
        const SizedBox(height: 4),
        const Divider(height: 18),
      ]),
    );
  }
}

class _SellerCard extends StatelessWidget {
  final ProductDetailModel detail;
  final int selectedIndex;
  final ValueChanged<int> onSellerSelected;

  const _SellerCard({required this.detail, required this.selectedIndex, required this.onSellerSelected});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    if (detail.allSellers.isEmpty) return const SizedBox.shrink();

    final seller = detail.allSellers[selectedIndex];
    final stockColor = seller.stock > 5 ? Brand.success : Brand.danger;
    final stockLabel = seller.stock == 0 ? 'Out of Stock' : seller.stock <= 5 ? 'Only ${seller.stock} left!' : 'In Stock';

    return Container(
      color: c.card,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.circle, size: 8, color: stockColor),
          const SizedBox(width: 6),
          Text(stockLabel, style: TextStyle(fontSize: 13, color: stockColor, fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Icon(Icons.local_shipping_outlined, size: 15, color: c.muted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              seller.deliveryDays <= 1 ? 'FREE delivery Tomorrow' : 'FREE delivery in ${seller.deliveryDays} days',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: c.inkSoft),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        if (seller.isOfficial)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: c.accentSoft,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: c.accentLine),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.verified_rounded, size: 15, color: c.accentDeep),
              const SizedBox(width: 6),
              Text('Valley Rush Official Store',
                  style: TextStyle(fontSize: 12, color: c.accentDeep, fontWeight: FontWeight.w700, letterSpacing: 0.2)),
            ]),
          ),
        GestureDetector(
          onTap: detail.allSellers.length > 1 ? () => _openSellerSheet(context) : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.line)),
            child: Row(children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(color: seller.isOfficial ? Brand.obsidian : c.card, shape: BoxShape.circle),
                child: seller.shopLogoUrl != null
                    ? ClipOval(
                        child: CachedNetworkImage(
                          imageUrl: seller.shopLogoUrl!,
                          fit: BoxFit.cover,
                          errorWidget: (_, _, _) => _ShopInitial(name: seller.shopName, official: seller.isOfficial),
                        ),
                      )
                    : _ShopInitial(name: seller.shopName, official: seller.isOfficial),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Sold by', style: TextStyle(fontSize: 11, color: c.muted)),
                  Row(children: [
                    Flexible(
                      child: Text(seller.shopName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.ink)),
                    ),
                    if (seller.isOfficial) ...[
                      const SizedBox(width: 4),
                      Icon(Icons.verified_rounded, size: 14, color: c.accentDeep),
                    ] else ...[
                      const SizedBox(width: 6),
                      Icon(Icons.star_rounded, size: 13, color: c.accent),
                      Text(' ${seller.shopRating.toStringAsFixed(1)}', style: TextStyle(fontSize: 11, color: c.muted)),
                    ],
                  ]),
                  if (seller.shopCity != null) Text(seller.shopCity!, style: TextStyle(fontSize: 11, color: c.muted)),
                ]),
              ),
              if (detail.allSellers.length > 1) ...[
                const SizedBox(width: 8),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: c.accentTile, borderRadius: BorderRadius.circular(10)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text('Change', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.accentDeep)),
                      const SizedBox(width: 3),
                      Text('(${detail.allSellers.length})', style: TextStyle(fontSize: 11, color: c.muted)),
                    ]),
                  ),
                  const SizedBox(height: 2),
                  Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: c.muted),
                ]),
              ],
            ]),
          ),
        ),
      ]),
    );
  }

  void _openSellerSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      showDragHandle: false,
      builder: (_) => _SellerSheet(sellers: detail.allSellers, selectedIndex: selectedIndex, onSelected: onSellerSelected),
    );
  }
}

class _ShopInitial extends StatelessWidget {
  final String name;
  final bool official;
  const _ShopInitial({required this.name, required this.official});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Center(
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: official ? Brand.saffronBright : c.muted),
      ),
    );
  }
}

class _SellerSheet extends StatefulWidget {
  final List<SellerModel> sellers;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  const _SellerSheet({required this.sellers, required this.selectedIndex, required this.onSelected});

  @override
  State<_SellerSheet> createState() => _SellerSheetState();
}

class _SellerSheetState extends State<_SellerSheet> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  late int _picked = widget.selectedIndex;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final filtered = widget.sellers.asMap().entries.where((e) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return e.value.shopName.toLowerCase().contains(q) || (e.value.shopCity?.toLowerCase().contains(q) ?? false);
    }).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.58,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      snap: true,
      snapSizes: const [0.58, 0.92],
      builder: (ctx, scrollCtrl) => Container(
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          border: Border.all(color: c.line),
        ),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Container(width: 40, height: 4, decoration: BoxDecoration(color: c.line, borderRadius: BorderRadius.circular(2))),
          ),
          const VrSheetHeader(title: 'Choose Seller'),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search by seller or city…',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('${filtered.length} seller${filtered.length == 1 ? '' : 's'} available',
                  style: TextStyle(fontSize: 12, color: c.muted)),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: filtered.isEmpty
                ? const EmptyState(icon: Icons.search_off_rounded, title: 'No sellers match')
                : ListView.builder(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final entry = filtered[i];
                      return _SellerSheetTile(
                        seller: entry.value,
                        isSelected: entry.key == _picked,
                        onTap: () {
                          setState(() => _picked = entry.key);
                          widget.onSelected(entry.key);
                          final nav = Navigator.of(context);
                          Future.delayed(const Duration(milliseconds: 220), () {
                            if (mounted) nav.pop();
                          });
                        },
                      );
                    },
                  ),
          ),
        ]),
      ),
    );
  }
}

class _SellerSheetTile extends StatelessWidget {
  final SellerModel seller;
  final bool isSelected;
  final VoidCallback onTap;
  const _SellerSheetTile({required this.seller, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? c.accentSoft : c.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: isSelected ? c.accent : c.line, width: isSelected ? 1.5 : 1),
        ),
        child: Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: seller.isOfficial ? Brand.obsidian : c.surface, shape: BoxShape.circle),
            child: seller.shopLogoUrl != null
                ? ClipOval(
                    child: CachedNetworkImage(
                      imageUrl: seller.shopLogoUrl!,
                      fit: BoxFit.cover,
                      errorWidget: (_, _, _) => _ShopInitial(name: seller.shopName, official: seller.isOfficial),
                    ),
                  )
                : _ShopInitial(name: seller.shopName, official: seller.isOfficial),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                  child: Text(seller.shopName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.ink)),
                ),
                if (seller.isOfficial) ...[
                  const SizedBox(width: 4),
                  Icon(Icons.verified_rounded, size: 14, color: c.accentDeep),
                ],
              ]),
              if (seller.shopCity != null) Text(seller.shopCity!, style: TextStyle(fontSize: 11, color: c.muted)),
              const SizedBox(height: 4),
              Row(children: [
                Icon(Icons.star_rounded, size: 13, color: c.accent),
                const SizedBox(width: 3),
                Text(seller.shopRating.toStringAsFixed(1), style: TextStyle(fontSize: 11, color: c.muted)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: seller.stock == 0 ? c.dangerBg : c.successBg, borderRadius: BorderRadius.circular(6)),
                  child: Text(
                    seller.stock == 0 ? 'Out of Stock' : 'In Stock',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: seller.stock == 0 ? Brand.danger : Brand.success),
                  ),
                ),
              ]),
            ]),
          ),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('₹${_rupee.format(seller.sellingPrice.round())}',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.ink)),
            if (seller.discountPercent > 0)
              Text('${seller.discountPercent}% off', style: const TextStyle(fontSize: 11, color: Brand.success, fontWeight: FontWeight.w600)),
            const SizedBox(height: 3),
            Text(seller.deliveryDays <= 1 ? 'Tomorrow' : '${seller.deliveryDays}d delivery',
                style: TextStyle(fontSize: 10, color: c.muted)),
            if (isSelected)
              Container(
                margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle),
                child: Icon(Icons.check, size: 10, color: c.onAccent),
              ),
          ]),
        ]),
      ),
    );
  }
}

class _DescriptionSection extends StatefulWidget {
  final String description;
  const _DescriptionSection({required this.description});

  @override
  State<_DescriptionSection> createState() => _DescriptionSectionState();
}

class _DescriptionSectionState extends State<_DescriptionSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Container(
      color: c.card,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Product Description', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: c.ink)),
        const SizedBox(height: 8),
        Text(
          widget.description,
          maxLines: _expanded ? null : 4,
          overflow: _expanded ? null : TextOverflow.ellipsis,
          style: TextStyle(fontSize: 13.5, color: c.inkSoft, height: 1.55),
        ),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: () => setState(() => _expanded = !_expanded),
          child: Text(_expanded ? 'Show less' : 'Read more',
              style: TextStyle(fontSize: 13, color: c.accentDeep, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }
}

class _SpecificationsTable extends StatelessWidget {
  final Map<String, dynamic> specs;
  const _SpecificationsTable({required this.specs});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final entries = specs.entries.toList();

    return Container(
      color: c.card,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Specifications', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: c.ink)),
        const SizedBox(height: 12),
        Table(
          columnWidths: const {0: FlexColumnWidth(2), 1: FlexColumnWidth(3)},
          border: TableBorder.all(color: c.line, borderRadius: BorderRadius.circular(10)),
          children: List.generate(entries.length, (i) {
            final isEven = i % 2 == 0;
            return TableRow(
              decoration: BoxDecoration(color: isEven ? c.surface : c.card),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Text(entries[i].key, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.muted)),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Text('${entries[i].value}', style: TextStyle(fontSize: 12.5, color: c.ink)),
                ),
              ],
            );
          }),
        ),
      ]),
    );
  }
}

class _ReviewsSection extends StatelessWidget {
  final ProductDetailModel detail;
  final VoidCallback onWrite;
  const _ReviewsSection({super.key, required this.detail, required this.onWrite});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Container(
      color: c.card,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Ratings & Reviews', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: c.ink)),
        const SizedBox(height: 12),
        if (detail.canReview || detail.myReview != null) ...[
          _WriteReviewPrompt(mine: detail.myReview, onTap: onWrite),
          const SizedBox(height: 14),
        ],
        if (detail.reviewCount > 0) ...[
          Row(children: [
            Column(children: [
              Text(detail.ratingAvg.toStringAsFixed(1), style: TextStyle(fontSize: 44, fontWeight: FontWeight.w700, color: c.ink)),
              _StarBar(rating: detail.ratingAvg, size: 16),
              const SizedBox(height: 4),
              Text('${detail.reviewCount} ratings', style: TextStyle(fontSize: 11, color: c.muted)),
            ]),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                children: List.generate(5, (i) {
                  final starLabel = 5 - i;
                  final count = detail.ratingBreakdown.length > i ? detail.ratingBreakdown[i] : 0;
                  final frac = detail.reviewCount > 0 ? count / detail.reviewCount : 0.0;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(children: [
                      Text('$starLabel', style: TextStyle(fontSize: 11, color: c.muted)),
                      const SizedBox(width: 4),
                      Icon(Icons.star_rounded, size: 12, color: c.accent),
                      const SizedBox(width: 6),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(value: frac, minHeight: 7, backgroundColor: c.line, color: c.accent),
                        ),
                      ),
                      const SizedBox(width: 6),
                      SizedBox(width: 24, child: Text('$count', style: TextStyle(fontSize: 11, color: c.muted))),
                    ]),
                  );
                }),
              ),
            ),
          ]),
          const Divider(height: 24),
          ...detail.reviews.map((r) => _ReviewCard(review: r)),
        ] else ...[
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(children: [
                Icon(Icons.rate_review_outlined, size: 44, color: c.faint),
                const SizedBox(height: 8),
                Text('No reviews yet', style: TextStyle(color: c.muted, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text('Customers who buy this can rate it after delivery.',
                    textAlign: TextAlign.center, style: TextStyle(color: c.faint, fontSize: 12)),
              ]),
            ),
          ),
        ],
      ]),
    );
  }
}

class _WriteReviewPrompt extends StatelessWidget {
  final ReviewModel? mine;
  final VoidCallback onTap;
  const _WriteReviewPrompt({required this.mine, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Material(
      color: c.accentSoft,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: c.accentLine)),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(mine == null ? 'You bought this. How was it?' : 'Your review',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: c.ink)),
                const SizedBox(height: 4),
                mine == null
                    ? Text('Rate it to help other customers', style: TextStyle(fontSize: 12.5, color: c.muted))
                    : StarRow(value: mine!.rating, size: 17),
              ]),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(20)),
              child: Text(mine == null ? 'Write a review' : 'Edit',
                  style: TextStyle(color: c.onAccent, fontSize: 12.5, fontWeight: FontWeight.w600)),
            ),
          ]),
        ),
      ),
    );
  }
}

class _ReviewCard extends ConsumerWidget {
  final ReviewModel review;
  const _ReviewCard({required this.review});

  static const _reasons = [
    'Offensive or abusive',
    'Spam or advertising',
    'Not about this product',
    'Shares personal information',
    'Other',
  ];

  Future<void> _report(BuildContext context, WidgetRef ref) async {
    if (!requireAuth(context, ref, action: 'report a review')) return;
    final reason = await showVrModalSheet<String>(
      context: context,
      title: 'Report this review',
      subtitle: "Tell us what's wrong. Our team reviews every report.",
      builder: (ctx) => SafeArea(
        top: false,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Divider(height: 1),
          for (final r in _reasons) ListTile(title: Text(r), onTap: () => Navigator.pop(ctx, r)),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (reason == null || !context.mounted) return;
    try {
      await ApiClient.dio.post('/api/reviews/${review.id}/report', data: {'reason': reason});
      if (context.mounted) showSnack(context, 'Thanks — our team will review it.');
    } catch (e) {
      if (context.mounted) showSnack(context, apiMessage(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.vr;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: c.accentTile,
            child: Text(
              review.userName.isNotEmpty ? review.userName[0].toUpperCase() : '?',
              style: TextStyle(color: c.accentDeep, fontWeight: FontWeight.w700, fontSize: 14),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(review.userName, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.ink)),
              if (review.verifiedPurchase)
                const Text('Verified Purchase', style: TextStyle(fontSize: 10.5, color: Brand.success, fontWeight: FontWeight.w600)),
            ]),
          ),
          _StarBar(rating: review.rating.toDouble(), size: 13),
          if (!review.mine)
            SizedBox(
              width: 32,
              height: 32,
              child: PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                tooltip: 'More',
                icon: Icon(Icons.more_vert, size: 18, color: c.muted),
                onSelected: (_) => _report(context, ref),
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'report',
                    child: Row(children: [Icon(Icons.flag_outlined, size: 18), SizedBox(width: 8), Text('Report review')]),
                  ),
                ],
              ),
            ),
        ]),
        if (review.title != null && review.title!.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(review.title!, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.ink)),
        ],
        if (review.body != null && review.body!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(review.body!, style: TextStyle(fontSize: 12.5, color: c.inkSoft, height: 1.45)),
        ],
      ]),
    );
  }
}

class _RelatedProducts extends StatelessWidget {
  final List<ProductModel> products;
  const _RelatedProducts({required this.products});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Container(
      color: c.card,
      margin: const EdgeInsets.only(top: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: Text('Related Products', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.ink)),
        ),
        SizedBox(
          height: kProductCardHeight,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: products.length,
            itemBuilder: (_, i) => ProductCard(product: products[i], onTap: () => context.push('/product/${products[i].id}')),
          ),
        ),
        const SizedBox(height: 16),
      ]),
    );
  }
}

class _StickyCartBar extends ConsumerWidget {
  final ProductDetailModel detail;
  final int sellerIndex;
  final bool adding;
  final Future<bool> Function() onAddToCart;
  final VoidCallback onBuyNow;

  const _StickyCartBar({
    required this.detail,
    required this.sellerIndex,
    required this.adding,
    required this.onAddToCart,
    required this.onBuyNow,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.vr;
    final seller = detail.allSellers.isNotEmpty ? detail.allSellers[sellerIndex] : null;
    final stock = seller?.stock ?? 0;
    final outOfStock = stock <= 0;
    final price = seller?.sellingPrice ?? detail.sellingPrice;
    final mrp = seller?.mrp ?? detail.mrp;
    final discount = seller?.discountPercent ?? detail.discountPercent;
    final shopProductId = seller?.shopProductId ?? detail.shopProductId;
    final cartItem = ref.watch(cartProvider.select((s) =>
        s.valueOrNull?.items.where((i) => i.shopProductId == shopProductId).firstOrNull));
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, bottomInset > 0 ? bottomInset + 6 : 10),
      child: LiquidGlassSurface(
        radius: 26,
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(rupees(price), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: c.ink, height: 1.1)),
                      if (discount > 0)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(rupees(mrp), style: TextStyle(fontSize: 11.5, color: c.faint, decoration: TextDecoration.lineThrough)),
                            const SizedBox(width: 5),
                            Text('$discount% off', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.success)),
                          ],
                        ),
                    ],
                  ),
                ),
                if (cartItem != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: c.accentTile,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: c.line.withValues(alpha: 0.75), width: 0.8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          onTap: () => ref.read(cartProvider.notifier).setListingQuantity(shopProductId, cartItem.quantity - 1),
                          child: Icon(
                            cartItem.quantity <= 1 ? Icons.delete_outline_rounded : Icons.remove_rounded,
                            size: 16,
                            color: cartItem.quantity <= 1 ? c.danger : c.ink,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('${cartItem.quantity} in cart',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.actionAccent)),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: cartItem.quantity >= cartItem.maxQuantity
                              ? null
                              : () => ref.read(cartProvider.notifier).setListingQuantity(shopProductId, cartItem.quantity + 1),
                          child: Icon(
                            Icons.add_rounded,
                            size: 16,
                            color: cartItem.quantity >= cartItem.maxQuantity ? c.faint : c.actionAccent,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(outOfStock ? Icons.cancel_rounded : Icons.check_circle_rounded,
                          size: 14, color: outOfStock ? c.danger : c.success),
                      const SizedBox(width: 4),
                      Text(outOfStock ? 'Out of stock' : 'In stock',
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: outOfStock ? c.danger : c.success)),
                    ],
                  ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: outOfStock || adding ? null : onBuyNow,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    side: BorderSide(color: c.line, width: 0.9),
                    backgroundColor: c.card,
                    shape: const StadiumBorder(),
                  ),
                  child: Text('Buy Now', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: outOfStock ? c.faint : c.ink)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SlideToAddCartControl(
              isAvailable: !outOfStock,
              isProcessing: adding,
              alreadyInCart: cartItem != null,
              onSlideComplete: onAddToCart,
            ),
          ],
        ),
      ),
    );
  }
}

class _StarBar extends StatelessWidget {
  final double rating;
  final double size;
  const _StarBar({required this.rating, required this.size});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final filled = i < rating.floor();
        final half = !filled && i < rating;
        return Icon(filled ? Icons.star_rounded : half ? Icons.star_half_rounded : Icons.star_outline_rounded,
            size: size, color: c.accent);
      }),
    );
  }
}

class _DetailError extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;
  const _DetailError({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: ErrorView(error: error, title: "Couldn't load product", onRetry: onRetry),
      );
}

class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String tooltip;
  final Color? color;
  const _RoundIconButton({required this.icon, required this.onTap, required this.tooltip, this.color});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: c.card,
        shape: CircleBorder(side: BorderSide(color: c.line)),
        child: SizedBox(
          width: 40,
          height: 40,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Icon(icon, size: 21, color: color ?? c.ink),
          ),
        ),
      ),
    );
  }
}
