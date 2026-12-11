import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../theme/brand.dart';

/// Computes responsive grid column count from available viewport width.
int vrGridColumns(double width, {int min = 2, int max = 4}) {
  if (width >= 960) return max.clamp(min, 4);
  if (width >= 620) return 3.clamp(min, max);
  return min;
}

/// Constrains wide tablet/foldable layouts to a readable Apple-inspired max width.
class VrConstrained extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;
  const VrConstrained({super.key, required this.child, this.maxWidth = 840, this.padding});

  @override
  Widget build(BuildContext context) {
    Widget content = ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth), child: child);
    if (padding != null) content = Padding(padding: padding!, child: content);
    return Center(heightFactor: 1.0, child: content);
  }
}

/// Crisp gallery/studio-pad image surface matching iOS `ProductImageWell` (`#FFFFFF` light, `#F3F2EE` dark).
class VrImage extends StatelessWidget {
  final String? url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double radius;
  final IconData fallbackIcon;
  final double fallbackSize;
  final EdgeInsetsGeometry padding;
  final Color? backdrop;
  final bool studioWell;

  const VrImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.radius = 12,
    this.fallbackIcon = Icons.shopping_bag_outlined,
    this.fallbackSize = 30,
    this.padding = EdgeInsets.zero,
    this.backdrop,
    this.studioWell = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final hasUrl = url != null && url!.trim().isNotEmpty;
    final bg = backdrop ?? (studioWell || fit == BoxFit.contain ? c.studioWell : c.accentTile);
    return Container(
      width: width,
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: c.isDark ? Colors.white.withValues(alpha: 0.14) : c.line.withValues(alpha: 0.75),
          width: 0.75,
        ),
      ),
      child: hasUrl
          ? Padding(
              padding: padding,
              child: CachedNetworkImage(
                imageUrl: url!.trim(),
                fit: fit,
                fadeInDuration: const Duration(milliseconds: 180),
                placeholder: (_, _) => Container(color: c.accentTile.withValues(alpha: 0.55)),
                errorWidget: (_, _, _) => _fallback(c),
              ),
            )
          : _fallback(c),
    );
  }

  Widget _fallback(VrColors c) => Container(
        color: c.accentTile.withValues(alpha: 0.6),
        alignment: Alignment.center,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: c.card, shape: BoxShape.circle),
          child: Icon(fallbackIcon, color: c.lilac, size: fallbackSize * 0.6),
        ),
      );
}
