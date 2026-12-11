import '../../../core/network/api_error.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/brand.dart';
import '../../reviews/rating_sheets.dart';
import '../../../core/network/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../../auth/models/home_model.dart';
import '../../../core/auth/auth_guard.dart';
import '../../cart/providers/cart_provider.dart';
import '../../home/widgets/product_card.dart';
import '../../wishlist/providers/wishlist_provider.dart';
import '../models/product_detail_model.dart';
import '../providers/product_provider.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/brand_widgets.dart' show showSnack;

final _rupee = NumberFormat('#,##,##0', 'en_IN');

class ProductDetailScreen extends ConsumerStatefulWidget {
  final int productId;
  const ProductDetailScreen({super.key, required this.productId});

  @override
  ConsumerState<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  int _imageIndex    = 0;
  int _sellerIndex   = 0;
  bool _addingToCart = false;
  late final PageController _pageController = PageController();
  final _reviewsKey = GlobalKey();

  /// Tapping the stars under the name brings the reviews into view.
  void _scrollToReviews() {
    final ctx = _reviewsKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic);
    }
  }

  Future<void> _writeReview(ProductDetailModel detail) async {
    final saved = await showReviewSheet(context,
        productId: detail.id, productName: detail.name, imageUrl: detail.imageUrl, existing: detail.myReview);
    if (saved) ref.invalidate(productDetailProvider(widget.productId));
  }

  @override
  void initState() {
    super.initState();
    // Fire-and-forget view ping — feeds "Most viewed" / "Recently viewed" rails.
    ApiClient.dio
        .post('${ApiConstants.products}/${widget.productId}/view')
        .ignore();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _toggleWishlist(int productId, bool wasWishlisted) async {
    if (!requireAuth(context, ref, action: 'save items to your wishlist')) return;
    try {
      final nowWishlisted =
          await ref.read(wishlistProvider.notifier).toggle(productId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 1),
            content: Text(nowWishlisted ? 'Added to wishlist' : 'Removed from wishlist'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update wishlist. Try again.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(productDetailProvider(widget.productId));
    final isWishlisted =
        ref.watch(wishlistIdsProvider).contains(widget.productId);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: detailAsync.view(
        loading: () => const _DetailSkeleton(),
        error: (e, _) => _DetailError(
          message: apiMessage(e),
          onRetry: () => ref
              .read(productDetailProvider(widget.productId).notifier)
              .refresh(),
        ),
        data: (detail) => Stack(
          children: [
            CustomScrollView(
              slivers: [
                // ── App bar + image gallery ─────────────────────
                _ImageGalleryAppBar(
                  detail: detail,
                  imageIndex: _imageIndex,
                  isWishlisted: isWishlisted,
                  pageController: _pageController,
                  onImageChanged: (i) => setState(() => _imageIndex = i),
                  onWishlistTap: () => _toggleWishlist(detail.id, isWishlisted),
                ),

                // ── Product name + badges ───────────────────────
                SliverToBoxAdapter(
                    child: _NameSection(detail: detail, onRatingTap: _scrollToReviews)),

                // ── Price section ───────────────────────────────
                SliverToBoxAdapter(
                    child: _PriceSection(
                  detail: detail,
                  selectedSellerIndex: _sellerIndex,
                )),

                // ── Seller card ─────────────────────────────────
                SliverToBoxAdapter(
                    child: _SellerCard(
                  detail: detail,
                  selectedIndex: _sellerIndex,
                  onSellerSelected: (i) => setState(() => _sellerIndex = i),
                )),

                // ── Description ─────────────────────────────────
                if (detail.description != null &&
                    detail.description!.isNotEmpty)
                  SliverToBoxAdapter(
                      child: _DescriptionSection(
                          description: detail.description!)),

                // ── Specifications ──────────────────────────────
                if (detail.specifications.isNotEmpty)
                  SliverToBoxAdapter(
                      child: _SpecificationsTable(
                          specs: detail.specifications)),

                // ── Ratings & Reviews ───────────────────────────
                SliverToBoxAdapter(
                    child: _ReviewsSection(
                        key: _reviewsKey, detail: detail, onWrite: () => _writeReview(detail))),

                // ── Related products ────────────────────────────
                if (detail.related.isNotEmpty)
                  SliverToBoxAdapter(
                      child: _RelatedProducts(
                          products: detail.related)),

                // Bottom padding for the sticky CTA
                const SliverToBoxAdapter(
                    child: SizedBox(height: 88)),
              ],
            ),

            // ── Sticky bottom CTA ───────────────────────────────
            Positioned(
              left: 0, right: 0, bottom: 0,
              child: _StickyCartBar(
                detail: detail,
                sellerIndex: _sellerIndex,
                adding: _addingToCart,
                onAddToCart: () => _addToCart(detail),
                onBuyNow:    () => _buyNow(detail),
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
      final cartNotifier = ref.read(cartProvider.notifier);
      await cartNotifier.refresh();
      final cart = ref.read(cartProvider).valueOrNull;
      if (cart == null) {
        throw Exception("Couldn't check your cart. Please try again.");
      }
      final alreadyInCart = cart.items.any((item) => item.shopProductId == seller.shopProductId);
      if (!alreadyInCart) {
        final error = await cartNotifier.setListingQuantity(seller.shopProductId, 1);
        if (error != null) throw Exception(error);
      }
      if (mounted) context.push('/cart');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(apiMessage(e)),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ));
      }
    } finally {
      if (mounted) setState(() => _addingToCart = false);
    }
  }

  Future<void> _addToCart(ProductDetailModel detail) async {
    if (!requireAuth(context, ref, action: 'add items to your cart')) return;
    setState(() => _addingToCart = true);
    try {
      final seller = detail.allSellers[_sellerIndex];
      await ref
          .read(cartProvider.notifier)
          .addToCart(seller.shopProductId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Added to cart'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: 'View Cart',
              textColor: Colors.white,
              onPressed: () => context.push('/cart'),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(apiMessage(e)),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _addingToCart = false);
    }
  }
}

// ── Image gallery SliverAppBar ────────────────────────────────────────────────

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
    final allImages = [
      if (detail.imageUrl != null) detail.imageUrl!,
      ...detail.galleryImages,
    ];

    return SliverAppBar(
      expandedHeight: allImages.length > 1 ? 380 : 300,
      pinned: true,
      stretch: true,
      backgroundColor: Colors.white,
      foregroundColor: AppColors.dark,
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
            color: isWishlisted ? Brand.deal : Brand.ink,
            onTap: onWishlistTap,
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        stretchModes: const [StretchMode.zoomBackground],
        background: allImages.isEmpty
            ? _EmptyImagePlaceholder()
            : _GalleryView(
                images: allImages,
                imageIndex: imageIndex,
                pageController: pageController,
                onPageChanged: onImageChanged,
                onThumbnailTap: (i) {
                  onImageChanged(i);
                  pageController.animateToPage(
                    i,
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeInOut,
                  );
                },
                onTap: () => _openFullscreen(context, allImages, imageIndex),
              ),
      ),
    );
  }

  void _openFullscreen(
      BuildContext context, List<String> images, int initial) {
    Navigator.push(
      context,
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black,
        pageBuilder: (_, animation, __) => FadeTransition(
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
    final hasThumbs = images.length > 1;
    return Container(
      color: Colors.white,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Main swipeable image
          Positioned.fill(
            bottom: hasThumbs ? 72 : 0,
            child: GestureDetector(
              onTap: onTap,
              child: PageView.builder(
                controller: pageController,
                itemCount: images.length,
                onPageChanged: onPageChanged,
                itemBuilder: (_, i) => CachedNetworkImage(
                  imageUrl: images[i],
                  fit: BoxFit.contain,
                  placeholder: (_, _) => Container(
                    color: AppColors.fill,
                    child: const Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 1.5,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  errorWidget: (_, _, _) => Container(
                    color: AppColors.fill,
                    child: const Center(
                      child: Icon(Icons.image_outlined,
                          size: 60, color: AppColors.textGrey),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // "Zoom" chip (bottom-right of image area)
          Positioned(
            right: 10,
            bottom: hasThumbs ? 80 : 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Brand.line),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.zoom_in_rounded, size: 15, color: Brand.inkSoft),
                  SizedBox(width: 4),
                  Text('Tap to zoom',
                      style: TextStyle(color: Brand.inkSoft, fontSize: 11, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ),

          // Counter pill (top-right, below AppBar)
          if (images.length > 1)
            Positioned(
              top: 52,
              right: 10,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Brand.line),
                ),
                child: Text(
                  '${imageIndex + 1} / ${images.length}',
                  style: const TextStyle(
                      color: Brand.inkSoft,
                      fontSize: 11,
                      fontWeight: FontWeight.w600),
                ),
              ),
            ),

          // Thumbnail strip
          if (hasThumbs)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                height: 72,
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(
                      top: BorderSide(color: Colors.grey.shade200)),
                ),
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 9),
                  itemCount: images.length,
                  itemBuilder: (_, i) => GestureDetector(
                    onTap: () => onThumbnailTap(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 50,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: i == imageIndex
                              ? AppColors.primary
                              : Colors.grey.shade200,
                          width: i == imageIndex ? 2 : 1,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: CachedNetworkImage(
                          imageUrl: images[i],
                          fit: BoxFit.cover,
                          placeholder: (_, _) =>
                              Container(color: AppColors.fill),
                          errorWidget: (_, _, _) =>
                              Container(color: AppColors.fill),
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
  @override
  Widget build(BuildContext context) => Container(
        color: AppColors.fill,
        child: const Center(
          child: Icon(Icons.image_outlined,
              size: 80, color: AppColors.textGrey),
        ),
      );
}

// ── Full-screen gallery with pinch-to-zoom ────────────────────────────────────

class _FullscreenGallery extends StatefulWidget {
  final List<String> images;
  final int initialIndex;
  const _FullscreenGallery({required this.images, required this.initialIndex});

  @override
  State<_FullscreenGallery> createState() => _FullscreenGalleryState();
}

class _FullscreenGalleryState extends State<_FullscreenGallery> {
  late int _current = widget.initialIndex;
  late final PageController _ctrl =
      PageController(initialPage: widget.initialIndex);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Swipeable + pinch-to-zoom images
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
                  placeholder: (_, _) => const Center(
                    child: CircularProgressIndicator(
                        strokeWidth: 1.5, color: AppColors.primary),
                  ),
                  errorWidget: (_, _, _) => const Icon(
                      Icons.image_outlined,
                      size: 80,
                      color: Colors.white30),
                ),
              ),
            ),
          ),

          // Top bar
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Spacer(),
                  if (widget.images.length > 1)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${_current + 1} / ${widget.images.length}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Hint label
          if (widget.images.length > 1)
            Positioned(
              bottom: MediaQuery.paddingOf(context).bottom + 76,
              left: 0,
              right: 0,
              child: Center(
                child: Text(
                  'Swipe  ·  Pinch to zoom',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.45),
                      fontSize: 11),
                ),
              ),
            ),

          // Bottom thumbnail strip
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
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    itemCount: widget.images.length,
                    itemBuilder: (_, i) => GestureDetector(
                      onTap: () => _ctrl.animateToPage(i,
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeInOut),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 46,
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: i == _current
                                ? AppColors.primary
                                : Colors.white.withValues(alpha: 0.3),
                            width: i == _current ? 2 : 1,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(5),
                          child: CachedNetworkImage(
                            imageUrl: widget.images[i],
                            fit: BoxFit.cover,
                            placeholder: (_, _) =>
                                Container(color: Colors.grey.shade800),
                          ),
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

// ── Name + badge row ──────────────────────────────────────────────────────────

class _NameSection extends StatelessWidget {
  final ProductDetailModel detail;
  final VoidCallback onRatingTap;
  const _NameSection({required this.detail, required this.onRatingTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Brand + category breadcrumb
          if (detail.brandName != null || detail.categoryName != null)
            Text(
              [
                if (detail.brandName != null) detail.brandName!,
                if (detail.categoryName != null) detail.categoryName!,
              ].join(' › '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 11, color: AppColors.textGrey),
            ),
          const SizedBox(height: 4),
          Text(
            detail.name,
            style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
                height: 1.3),
          ),
          const SizedBox(height: 8),
          // Rating row
          if (detail.reviewCount > 0)
            GestureDetector(
              onTap: onRatingTap,
              child: Row(
                children: [
                  _StarBar(rating: detail.ratingAvg, size: 14),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      '${detail.ratingAvg.toStringAsFixed(1)} (${detail.reviewCount} ratings)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.primary),
                    ),
                  ),
                ],
              ),
            )
          else
            const Text('No reviews yet',
                style: TextStyle(
                    fontSize: 12, color: AppColors.textGrey)),
          const SizedBox(height: 10),
          const Divider(height: 1),
        ],
      ),
    );
  }
}

// ── Price section ─────────────────────────────────────────────────────────────

class _PriceSection extends StatelessWidget {
  final ProductDetailModel detail;
  final int selectedSellerIndex;

  const _PriceSection({
    required this.detail,
    required this.selectedSellerIndex,
  });

  @override
  Widget build(BuildContext context) {
    final seller = detail.allSellers.isNotEmpty
        ? detail.allSellers[selectedSellerIndex]
        : null;
    final price    = seller?.sellingPrice ?? detail.sellingPrice;
    final mrp      = seller?.mrp         ?? detail.mrp;
    final discount = seller?.discountPercent ?? detail.discountPercent;
    final savings  = mrp - price;

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Price, MRP (struck) and the saving, on one line.
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 10,
            runSpacing: 2,
            children: [
              Text(
                '₹${_rupee.format(price.round())}',
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Brand.ink, height: 1.1),
              ),
              if (discount > 0) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text.rich(TextSpan(children: [
                    const TextSpan(text: 'MRP ', style: TextStyle(color: Brand.faint)),
                    TextSpan(
                      text: '₹${_rupee.format(mrp.round())}',
                      style: const TextStyle(
                          color: Brand.faint, decoration: TextDecoration.lineThrough, decorationColor: Brand.faint),
                    ),
                  ]), style: const TextStyle(fontSize: 14)),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text('$discount% off',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Brand.success)),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Row(children: [
            if (discount > 0) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: Brand.successBg, borderRadius: BorderRadius.circular(6)),
                child: Text('You save ₹${_rupee.format(savings.round())}',
                    style: const TextStyle(fontSize: 12, color: Brand.success, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 8),
            ],
            const Text('Inclusive of all taxes', style: TextStyle(fontSize: 11.5, color: Brand.muted)),
          ]),
          const SizedBox(height: 4),
          const Divider(height: 16),
        ],
      ),
    );
  }
}

// ── Seller card ───────────────────────────────────────────────────────────────

class _SellerCard extends StatelessWidget {
  final ProductDetailModel detail;
  final int selectedIndex;
  final ValueChanged<int> onSellerSelected;

  const _SellerCard({
    required this.detail,
    required this.selectedIndex,
    required this.onSellerSelected,
  });

  @override
  Widget build(BuildContext context) {
    if (detail.allSellers.isEmpty) return const SizedBox.shrink();

    final seller = detail.allSellers[selectedIndex];
    final stockColor = seller.stock > 5 ? AppColors.success : AppColors.error;
    final stockLabel = seller.stock == 0
        ? 'Out of Stock'
        : seller.stock <= 5
            ? 'Only ${seller.stock} left!'
            : 'In Stock';

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Stock status
          Row(
            children: [
              Icon(Icons.circle, size: 8, color: stockColor),
              const SizedBox(width: 6),
              Text(stockLabel,
                  style: TextStyle(
                      fontSize: 13,
                      color: stockColor,
                      fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 8),

          // Delivery
          Row(
            children: [
              const Icon(Icons.local_shipping_outlined,
                  size: 14, color: AppColors.textGrey),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  seller.deliveryDays <= 1
                      ? 'FREE delivery Tomorrow'
                      : 'FREE delivery in ${seller.deliveryDays} days',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.textDark),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Official badge
          if (seller.isOfficial)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Brand.lavender,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Brand.lavenderLine),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.verified_rounded, size: 15, color: AppColors.primary),
                  SizedBox(width: 6),
                  Text('Valley Rush Official Store',
                      style: TextStyle(
                          fontSize: 12,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3)),
                ],
              ),
            ),

          // Compact seller tile — taps open the picker sheet
          GestureDetector(
            onTap: detail.allSellers.length > 1
                ? () => _openSellerSheet(context)
                : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  // Logo circle or initial
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: seller.isOfficial
                          ? AppColors.dark
                          : AppColors.border,
                      shape: BoxShape.circle,
                    ),
                    child: seller.shopLogoUrl != null
                        ? ClipOval(
                            child: CachedNetworkImage(
                              imageUrl: seller.shopLogoUrl!,
                              fit: BoxFit.cover,
                              errorWidget: (_, _, _) => _ShopInitial(
                                  name: seller.shopName,
                                  official: seller.isOfficial),
                            ),
                          )
                        : _ShopInitial(
                            name: seller.shopName,
                            official: seller.isOfficial),
                  ),
                  const SizedBox(width: 10),
                  // Shop name + city + rating
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Sold by',
                            style: TextStyle(
                                fontSize: 11, color: AppColors.textGrey)),
                        Row(
                          children: [
                            Flexible(
                              child: Text(seller.shopName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textDark)),
                            ),
                            if (seller.isOfficial) ...[
                              const SizedBox(width: 4),
                              const Icon(Icons.verified,
                                  size: 14, color: AppColors.primary),
                            ] else ...[
                              const SizedBox(width: 6),
                              Icon(Icons.star,
                                  size: 12, color: AppColors.primary),
                              Text(' ${seller.shopRating.toStringAsFixed(1)}',
                                  style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textGrey)),
                            ],
                          ],
                        ),
                        if (seller.shopCity != null)
                          Text(seller.shopCity!,
                              style: const TextStyle(
                                  fontSize: 11, color: AppColors.textGrey)),
                      ],
                    ),
                  ),
                  // "Change (N)" badge
                  if (detail.allSellers.length > 1) ...[
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color:
                                AppColors.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('Change',
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.dark)),
                              const SizedBox(width: 3),
                              Text('(${detail.allSellers.length})',
                                  style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textGrey)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Icon(Icons.keyboard_arrow_down_rounded,
                            size: 16, color: AppColors.textGrey),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openSellerSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      showDragHandle: false, // the sheet draws its own
      builder: (_) => _SellerSheet(
        sellers: detail.allSellers,
        selectedIndex: selectedIndex,
        onSelected: onSellerSelected,
      ),
    );
  }
}

class _ShopInitial extends StatelessWidget {
  final String name;
  final bool official;
  const _ShopInitial({required this.name, required this.official});

  @override
  Widget build(BuildContext context) => Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: official ? AppColors.primary : AppColors.textGrey),
        ),
      );
}

// ── Seller picker bottom sheet ────────────────────────────────────────────────

class _SellerSheet extends StatefulWidget {
  final List<SellerModel> sellers;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const _SellerSheet({
    required this.sellers,
    required this.selectedIndex,
    required this.onSelected,
  });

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
    final filtered = widget.sellers.asMap().entries.where((e) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return e.value.shopName.toLowerCase().contains(q) ||
          (e.value.shopCity?.toLowerCase().contains(q) ?? false);
    }).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.58,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      snap: true,
      snapSizes: const [0.58, 0.92],
      builder: (ctx, scrollCtrl) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          boxShadow: [
            BoxShadow(
                color: Color(0x22000000),
                blurRadius: 20,
                offset: Offset(0, -4)),
          ],
        ),
        child: Column(
          children: [
            // Drag handle
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 8, 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Text('Choose Seller',
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.pop(context),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),

            // Search field
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Search by seller or city…',
                  hintStyle: const TextStyle(
                      fontSize: 13, color: AppColors.textGrey),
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
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(
                        color: AppColors.primary, width: 1.5),
                  ),
                  filled: true,
                  fillColor: AppColors.surface,
                ),
              ),
            ),

            // Count label
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${filtered.length} seller${filtered.length == 1 ? '' : 's'} available',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textGrey),
                ),
              ),
            ),

            const Divider(height: 1),

            // Seller list
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.search_off,
                              size: 40, color: Colors.grey.shade300),
                          const SizedBox(height: 8),
                          const Text('No sellers match',
                              style: TextStyle(color: AppColors.textGrey)),
                        ],
                      ),
                    )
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
                            Future.delayed(
                              const Duration(milliseconds: 220),
                              () {
                                if (mounted) nav.pop();
                              },
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SellerSheetTile extends StatelessWidget {
  final SellerModel seller;
  final bool isSelected;
  final VoidCallback onTap;

  const _SellerSheetTile({
    required this.seller,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.06)
              : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Logo / initial
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: seller.isOfficial
                    ? AppColors.dark
                    : AppColors.fill,
                shape: BoxShape.circle,
              ),
              child: seller.shopLogoUrl != null
                  ? ClipOval(
                      child: CachedNetworkImage(
                        imageUrl: seller.shopLogoUrl!,
                        fit: BoxFit.cover,
                        errorWidget: (_, _, _) => _ShopInitial(
                            name: seller.shopName,
                            official: seller.isOfficial),
                      ),
                    )
                  : _ShopInitial(
                      name: seller.shopName, official: seller.isOfficial),
            ),
            const SizedBox(width: 12),

            // Name + city + rating + stock
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(seller.shopName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? AppColors.dark
                                    : AppColors.textDark)),
                      ),
                      if (seller.isOfficial) ...[
                        const SizedBox(width: 4),
                        const Icon(Icons.verified,
                            size: 14, color: AppColors.primary),
                      ],
                    ],
                  ),
                  if (seller.shopCity != null)
                    Text(seller.shopCity!,
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textGrey)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.star, size: 12, color: AppColors.primary),
                      const SizedBox(width: 3),
                      Text(seller.shopRating.toStringAsFixed(1),
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.textGrey)),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: seller.stock == 0
                              ? AppColors.error.withValues(alpha: 0.1)
                              : AppColors.success.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          seller.stock == 0 ? 'Out of Stock' : 'In Stock',
                          style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: seller.stock == 0
                                  ? AppColors.error
                                  : AppColors.success),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),

            // Price + discount + delivery + checkmark
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '₹${_rupee.format(seller.sellingPrice.round())}',
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark),
                ),
                if (seller.discountPercent > 0)
                  Text('${seller.discountPercent}% off',
                      style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.success,
                          fontWeight: FontWeight.w500)),
                const SizedBox(height: 3),
                Text(
                  seller.deliveryDays <= 1
                      ? 'Tomorrow'
                      : '${seller.deliveryDays}d delivery',
                  style: const TextStyle(
                      fontSize: 10, color: AppColors.textGrey),
                ),
                if (isSelected)
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.check,
                        size: 10, color: Colors.white),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Description ───────────────────────────────────────────────────────────────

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
    return Container(
      color: Colors.white,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Product Description',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark)),
          const SizedBox(height: 8),
          Text(
            widget.description,
            maxLines: _expanded ? null : 4,
            overflow: _expanded ? null : TextOverflow.ellipsis,
            style: const TextStyle(
                fontSize: 13,
                color: AppColors.textGrey,
                height: 1.5),
          ),
          const SizedBox(height: 6),
          GestureDetector(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Text(
              _expanded ? 'Show less' : 'Read more',
              style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Specifications table ──────────────────────────────────────────────────────

class _SpecificationsTable extends StatelessWidget {
  final Map<String, dynamic> specs;
  const _SpecificationsTable({required this.specs});

  @override
  Widget build(BuildContext context) {
    final entries = specs.entries.toList();

    return Container(
      color: Colors.white,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Specifications',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark)),
          const SizedBox(height: 10),
          Table(
            columnWidths: const {
              0: FlexColumnWidth(2),
              1: FlexColumnWidth(3),
            },
            border: TableBorder.all(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(6),
            ),
            children: List.generate(entries.length, (i) {
              final isEven = i % 2 == 0;
              return TableRow(
                decoration: BoxDecoration(
                  color: isEven
                      ? AppColors.surface
                      : Colors.white,
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 8),
                    child: Text(
                      entries[i].key,
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textGrey),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 8),
                    child: Text(
                      '${entries[i].value}',
                      style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textDark),
                    ),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}

// ── Ratings & Reviews ─────────────────────────────────────────────────────────

class _ReviewsSection extends StatelessWidget {
  final ProductDetailModel detail;
  final VoidCallback onWrite;
  const _ReviewsSection({super.key, required this.detail, required this.onWrite});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Ratings & Reviews',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark)),
          const SizedBox(height: 12),

          // Customers who received this product can review it (or edit theirs).
          if (detail.canReview || detail.myReview != null) ...[
            _WriteReviewPrompt(mine: detail.myReview, onTap: onWrite),
            const SizedBox(height: 14),
          ],

          if (detail.reviewCount > 0) ...[
            // Overall rating + breakdown
            Row(
              children: [
                // Big number
                Column(
                  children: [
                    Text(
                      detail.ratingAvg.toStringAsFixed(1),
                      style: const TextStyle(
                          fontSize: 44,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark),
                    ),
                    _StarBar(rating: detail.ratingAvg, size: 16),
                    const SizedBox(height: 4),
                    Text(
                      '${detail.reviewCount} ratings',
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textGrey),
                    ),
                  ],
                ),
                const SizedBox(width: 16),
                // Bar chart
                Expanded(
                  child: Column(
                    children: List.generate(5, (i) {
                      final starLabel = 5 - i;
                      final count = detail.ratingBreakdown.length > i
                          ? detail.ratingBreakdown[i]
                          : 0;
                      final frac = detail.reviewCount > 0
                          ? count / detail.reviewCount
                          : 0.0;
                      return Padding(
                        padding:
                            const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            Text('$starLabel',
                                style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textGrey)),
                            const SizedBox(width: 4),
                            const Icon(Icons.star,
                                size: 11, color: AppColors.primary),
                            const SizedBox(width: 6),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: frac,
                                  minHeight: 7,
                                  backgroundColor:
                                      AppColors.border,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            SizedBox(
                              width: 24,
                              child: Text('$count',
                                  style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textGrey)),
                            ),
                          ],
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
            const Divider(height: 20),

            // Individual reviews
            ...detail.reviews.map((r) => _ReviewCard(review: r)),

          ] else ...[
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  children: [
                    Icon(Icons.rate_review_outlined,
                        size: 48, color: AppColors.textGrey),
                    SizedBox(height: 8),
                    Text('No reviews yet',
                        style: TextStyle(color: AppColors.textGrey)),
                    SizedBox(height: 2),
                    Text('Customers who buy this can rate it after delivery.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textGrey, fontSize: 12)),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Rate this product" for a customer who received it, or their own stars with Edit.
class _WriteReviewPrompt extends StatelessWidget {
  final ReviewModel? mine;
  final VoidCallback onTap;
  const _WriteReviewPrompt({required this.mine, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: Brand.lavender,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Brand.lavenderLine)),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(mine == null ? 'You bought this. How was it?' : 'Your review',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Brand.ink)),
                  const SizedBox(height: 4),
                  mine == null
                      ? const Text('Rate it to help other customers',
                          style: TextStyle(fontSize: 12.5, color: Brand.muted))
                      : StarRow(value: mine!.rating, size: 17),
                ]),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(color: Brand.violet, borderRadius: BorderRadius.circular(20)),
                child: Text(mine == null ? 'Write a review' : 'Edit',
                    style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
              ),
            ]),
          ),
        ),
      );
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

  /// Report an objectionable review; customer care hides or removes it.
  Future<void> _report(BuildContext context, WidgetRef ref) async {
    if (!requireAuth(context, ref, action: 'report a review')) return;
    final reason = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 4),
            child: Text('Report this review', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text("Tell us what's wrong. Our team reviews every report.",
                style: TextStyle(fontSize: 13, color: AppColors.textGrey)),
          ),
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
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Avatar
              CircleAvatar(
                radius: 16,
                backgroundColor: Brand.lavenderTile,
                child: Text(
                  review.userName.isNotEmpty
                      ? review.userName[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(review.userName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600)),
                    if (review.verifiedPurchase)
                      const Text('Verified Purchase',
                          style: TextStyle(
                              fontSize: 10,
                              color: AppColors.success,
                              fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
              _StarBar(rating: review.rating.toDouble(), size: 13),
              if (!review.mine)
                SizedBox(
                  width: 32,
                  height: 32,
                  child: PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    tooltip: 'More',
                    icon: const Icon(Icons.more_vert, size: 18, color: AppColors.textGrey),
                    onSelected: (_) => _report(context, ref),
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'report',
                        child: Row(children: [
                          Icon(Icons.flag_outlined, size: 18),
                          SizedBox(width: 8),
                          Text('Report review'),
                        ]),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (review.title != null && review.title!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(review.title!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark)),
          ],
          if (review.body != null && review.body!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(review.body!,
                style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textGrey,
                    height: 1.4)),
          ],
        ],
      ),
    );
  }
}

// ── Related products ──────────────────────────────────────────────────────────

class _RelatedProducts extends StatelessWidget {
  final List<ProductModel> products;
  const _RelatedProducts({required this.products});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      margin: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(14, 14, 14, 8),
            child: Text('Related Products',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark)),
          ),
          SizedBox(
            height: kProductCardHeight,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: products.length,
              itemBuilder: (_, i) => ProductCard(
                product: products[i],
                onTap: () => context.push('/product/${products[i].id}'),
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],
      ),
    );
  }
}

// ── Sticky bottom CTA ─────────────────────────────────────────────────────────

class _StickyCartBar extends StatelessWidget {
  final ProductDetailModel detail;
  final int sellerIndex;
  final bool adding;
  final VoidCallback onAddToCart;
  final VoidCallback onBuyNow;

  const _StickyCartBar({
    required this.detail,
    required this.sellerIndex,
    required this.adding,
    required this.onAddToCart,
    required this.onBuyNow,
  });

  @override
  Widget build(BuildContext context) {
    final seller = detail.allSellers.isNotEmpty
        ? detail.allSellers[sellerIndex]
        : null;
    final outOfStock = (seller?.stock ?? 0) <= 0;

    return Container(
      padding: EdgeInsets.fromLTRB(
          16, 12, 16, MediaQuery.paddingOf(context).bottom + 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: Brand.line)),
        boxShadow: const [BoxShadow(color: Color(0x0F1E1145), blurRadius: 16, offset: Offset(0, -4))],
      ),
      child: Row(
        children: [
          // Add to Cart
          Expanded(
            child: OutlinedButton(
              onPressed: outOfStock || adding ? null : onAddToCart,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 50),
                side: BorderSide(color: outOfStock ? Brand.line : Brand.violet, width: 1.4),
                shape: const StadiumBorder(),
              ),
              child: adding
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary))
                  : Text(
                      outOfStock ? 'Out of Stock' : 'Add to Cart',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: outOfStock ? Brand.faint : Brand.violet)),
            ),
          ),
          const SizedBox(width: 12),
          // Buy Now
          Expanded(
            child: ElevatedButton(
              onPressed: outOfStock || adding ? null : onBuyNow,
              style: ElevatedButton.styleFrom(
                backgroundColor: Brand.violet,
                foregroundColor: Colors.white,
                disabledBackgroundColor: Brand.lavenderLine,
                disabledForegroundColor: Brand.faint,
                minimumSize: const Size(0, 50),
                elevation: 0,
                shape: const StadiumBorder(),
              ),
              child: const Text('Buy Now',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Star widget ───────────────────────────────────────────────────────────────

class _StarBar extends StatelessWidget {
  final double rating;
  final double size;
  const _StarBar({required this.rating, required this.size});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final filled = i < rating.floor();
        final half = !filled && i < rating;
        return Icon(
          filled
              ? Icons.star
              : half
                  ? Icons.star_half
                  : Icons.star_outline,
          size: size,
          color: AppColors.primary,
        );
      }),
    );
  }
}

// ── Skeleton / Error ──────────────────────────────────────────────────────────

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) => Shimmer.fromColors(
        baseColor: AppColors.border,
        highlightColor: AppColors.fill,
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(height: 320, color: Colors.white),
              const SizedBox(height: 8),
              Container(
                  margin: const EdgeInsets.all(14),
                  height: 20,
                  color: Colors.white),
              Container(
                  margin: const EdgeInsets.symmetric(horizontal: 14),
                  height: 16,
                  width: 200,
                  color: Colors.white),
              const SizedBox(height: 20),
              Container(
                  margin: const EdgeInsets.symmetric(horizontal: 14),
                  height: 40,
                  color: Colors.white),
            ],
          ),
        ),
      );
}

class _DetailError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _DetailError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(backgroundColor: Colors.white, elevation: 0),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.wifi_off_outlined,
                    size: 56, color: AppColors.textGrey),
                const SizedBox(height: 12),
                Text(message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textGrey)),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
}

/// White round button with a soft shadow, for use over product photos.
class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String tooltip;
  final Color color;
  const _RoundIconButton({required this.icon, required this.onTap, required this.tooltip, this.color = Brand.ink});

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.white,
          shape: const CircleBorder(),
          elevation: 0,
          shadowColor: Colors.transparent,
          child: Ink(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Color(0x1F1E1145), blurRadius: 10, offset: Offset(0, 2))],
              color: Colors.white,
            ),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: Icon(icon, size: 21, color: color),
            ),
          ),
        ),
      );
}
