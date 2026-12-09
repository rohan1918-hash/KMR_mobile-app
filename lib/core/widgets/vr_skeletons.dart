import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../theme/brand.dart';
import 'vr_responsive.dart';

/// Theme-aware shimmering placeholder box.
class VrSkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;
  const VrSkeletonBox({super.key, this.width, required this.height, this.radius = 12});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(color: c.shimmerBase, borderRadius: BorderRadius.circular(radius)),
    );
  }
}

/// Wraps skeleton children in a single theme-aware shimmer sweep.
class VrShimmer extends StatelessWidget {
  final Widget child;
  const VrShimmer({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Shimmer.fromColors(
      baseColor: c.shimmerBase,
      highlightColor: c.shimmerHighlight,
      child: child,
    );
  }
}

/// Concentric Kinetic Emblem loader matching `FullScreenLoadingView` in `ValleyRush_Ios`.
class FullScreenLoadingView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color? accent;
  final Color? background;

  const FullScreenLoadingView({
    super.key,
    this.icon = Icons.shopping_basket_rounded,
    required this.title,
    this.subtitle = 'Just a moment…',
    this.accent,
    this.background,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final effAccent = accent ?? c.actionAccent;
    final emblemFill = LinearGradient(
      colors: c.isDark ? const [Color(0xFF1E212B), Color(0xFF13151C)] : const [Colors.white, Color(0xFFFAF8F3)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
    return Container(
      color: background ?? c.surface,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 120,
            height: 120,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [effAccent.withValues(alpha: c.isDark ? 0.24 : 0.16), Colors.transparent],
                    ),
                  ),
                ),
                SizedBox(
                  width: 92,
                  height: 92,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: effAccent,
                    backgroundColor: effAccent.withValues(alpha: 0.14),
                  ),
                ),
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: emblemFill,
                    border: Border.all(color: effAccent.withValues(alpha: 0.35)),
                    boxShadow: [
                      BoxShadow(color: effAccent.withValues(alpha: c.isDark ? 0.24 : 0.14), blurRadius: 14, offset: const Offset(0, 6)),
                    ],
                  ),
                  child: Icon(icon, size: 24, color: effAccent),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: c.ink, letterSpacing: -0.2),
          ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(subtitle, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: c.muted)),
          ],
        ],
      ),
    );
  }
}

/// Minimalist skeleton for 2-to-4-column product grids matching iOS `ProductGridSkeleton`.
class VrProductGridSkeleton extends StatelessWidget {
  final int count;
  final double cardHeight;
  const VrProductGridSkeleton({super.key, this.count = 6, this.cardHeight = 260});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return LayoutBuilder(builder: (_, constraints) {
      final cols = vrGridColumns(constraints.maxWidth);
      return VrShimmer(
        child: GridView.builder(
          padding: const EdgeInsets.all(14),
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            mainAxisExtent: cardHeight,
          ),
          itemCount: count,
          itemBuilder: (_, _) => Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: c.line),
            ),
            child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              VrSkeletonBox(height: 122, radius: 12),
              SizedBox(height: 8),
              VrSkeletonBox(width: 56, height: 9, radius: 5),
              SizedBox(height: 6),
              VrSkeletonBox(height: 12, radius: 6),
              SizedBox(height: 5),
              VrSkeletonBox(width: 104, height: 12, radius: 6),
              Spacer(),
              VrSkeletonBox(width: 68, height: 15, radius: 7),
            ]),
          ),
        ),
      );
    });
  }
}

/// Skeleton for list-based screens (orders, notifications, addresses, wishlist, support).
class VrListSkeleton extends StatelessWidget {
  final int count;
  final double itemHeight;
  const VrListSkeleton({super.key, this.count = 5, this.itemHeight = 96});

  @override
  Widget build(BuildContext context) => VrShimmer(
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemCount: count,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, _) => VrSkeletonBox(height: itemHeight, radius: 18),
        ),
      );
}

/// Skeleton for detail pages (product detail, restaurant menu, order detail).
class VrDetailSkeleton extends StatelessWidget {
  const VrDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) => VrShimmer(
        child: ListView(
          padding: const EdgeInsets.all(14),
          physics: const NeverScrollableScrollPhysics(),
          children: const [
            VrSkeletonBox(height: 292, radius: 22),
            SizedBox(height: 14),
            VrSkeletonBox(height: 148, radius: 18),
            SizedBox(height: 14),
            VrSkeletonBox(height: 96, radius: 18),
          ],
        ),
      );
}
