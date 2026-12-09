import 'package:cached_network_image/cached_network_image.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

import '../../../core/theme/brand.dart';
import '../../auth/models/home_model.dart';

/// Promo carousel in Obsidian & Golden Saffron luxury styling.
class HomeBannerSlider extends StatefulWidget {
  final List<BannerModel> banners;
  final void Function(BannerModel)? onTap;
  const HomeBannerSlider({super.key, required this.banners, this.onTap});

  @override
  State<HomeBannerSlider> createState() => _HomeBannerSliderState();
}

class _HomeBannerSliderState extends State<HomeBannerSlider> {
  int _current = 0;
  final _controller = CarouselSliderController();

  @override
  Widget build(BuildContext context) {
    if (widget.banners.isEmpty) return const SizedBox.shrink();
    final c = context.vr;
    return Column(children: [
      CarouselSlider.builder(
        carouselController: _controller,
        itemCount: widget.banners.length,
        options: CarouselOptions(
          height: 176,
          viewportFraction: 0.9,
          autoPlay: widget.banners.length > 1,
          autoPlayInterval: const Duration(seconds: 5),
          autoPlayCurve: Curves.easeInOutCubic,
          enableInfiniteScroll: widget.banners.length > 1,
          padEnds: true,
          onPageChanged: (i, _) => setState(() => _current = i),
        ),
        itemBuilder: (_, i, _) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: BannerCard(banner: widget.banners[i], onTap: () => widget.onTap?.call(widget.banners[i])),
        ),
      ),
      if (widget.banners.length > 1) ...[
        const SizedBox(height: 10),
        AnimatedSmoothIndicator(
          activeIndex: _current,
          count: widget.banners.length,
          onDotClicked: _controller.animateToPage,
          effect: ExpandingDotsEffect(
            dotHeight: 6,
            dotWidth: 6,
            expansionFactor: 3.4,
            spacing: 5,
            activeDotColor: c.isDark ? Brand.saffronLight : Brand.obsidianAction,
            dotColor: c.line,
          ),
        ),
      ],
    ]);
  }
}

class BannerCard extends StatelessWidget {
  final BannerModel banner;
  final VoidCallback onTap;
  const BannerCard({super.key, required this.banner, required this.onTap});

  Color? _tint() {
    final hex = banner.bgColorHex;
    if (hex == null || !RegExp(r'^#?[0-9a-fA-F]{6}$').hasMatch(hex)) return null;
    return Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    final tint = _tint();
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Container(
          decoration: BoxDecoration(
            gradient: tint == null
                ? Brand.hero
                : LinearGradient(
                    colors: [Color.lerp(tint, Brand.obsidian, 0.35)!, tint],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
            border: Border.all(color: Brand.saffronBright.withValues(alpha: 0.24), width: 0.85),
          ),
          child: Stack(children: [
            Positioned(
              right: -40,
              top: -50,
              child: Container(
                width: 210,
                height: 210,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [Brand.saffronBright.withValues(alpha: 0.22), Colors.transparent]),
                ),
              ),
            ),
            if (banner.imageUrl != null && banner.imageUrl!.isNotEmpty) ...[
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: 160,
                child: CachedNetworkImage(
                  imageUrl: banner.imageUrl!,
                  fit: BoxFit.cover,
                  errorWidget: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xD90D0F14), Color(0x990D0F14), Colors.transparent],
                      stops: [0.0, 0.45, 0.85],
                    ),
                  ),
                ),
              ),
            ],
            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                18,
                (banner.imageUrl != null && banner.imageUrl!.isNotEmpty) ? 148 : 20,
                18,
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(banner.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700, height: 1.15, letterSpacing: -0.3)),
                if (banner.subtitle != null && banner.subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(banner.subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Brand.saffronLight.withValues(alpha: 0.92), fontSize: 12.5, height: 1.3)),
                ],
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.fromLTRB(6, 5, 14, 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      width: 22,
                      height: 22,
                      decoration: const BoxDecoration(color: Brand.saffronBright, shape: BoxShape.circle),
                      child: const Icon(Icons.arrow_forward_rounded, size: 14, color: Brand.obsidian),
                    ),
                    const SizedBox(width: 8),
                    const Text('Shop now', style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
