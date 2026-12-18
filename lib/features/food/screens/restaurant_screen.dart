import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/api_error.dart';
import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_skeletons.dart';
import '../../cart/providers/cart_provider.dart';
import '../models/food_models.dart';
import '../providers/food_providers.dart';
import '../widgets/food_widgets.dart';

/// One restaurant: cover photo, details, menu sections, and persistent cart bar.
class RestaurantScreen extends ConsumerStatefulWidget {
  final int restaurantId;
  const RestaurantScreen({super.key, required this.restaurantId});
  @override
  ConsumerState<RestaurantScreen> createState() => _RestaurantScreenState();
}

class _RestaurantScreenState extends ConsumerState<RestaurantScreen> {
  bool _vegOnly = false;
  final _sectionKeys = <String, GlobalKey>{};

  void _jumpTo(String title) {
    final ctx = _sectionKeys[title]?.currentContext;
    if (ctx != null) Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final menu = ref.watch(restaurantMenuProvider(widget.restaurantId));
    return Scaffold(
      backgroundColor: c.page,
      body: menu.when(
        loading: () => const SafeArea(child: VrDetailSkeleton()),
        error: (e, _) => SafeArea(
          child: Column(children: [
            Align(alignment: Alignment.centerLeft, child: BackButton(onPressed: () => Navigator.maybePop(context))),
            Expanded(
              child: EmptyState(
                icon: Icons.restaurant_rounded,
                title: "Couldn't open this restaurant",
                message: apiMessage(e),
                actionLabel: 'Retry',
                onAction: () => ref.invalidate(restaurantMenuProvider(widget.restaurantId)),
                isError: true,
              ),
            ),
          ]),
        ),
        data: (m) => _body(m),
      ),
      bottomNavigationBar: _CartBar(restaurantId: widget.restaurantId),
    );
  }

  Widget _body(RestaurantMenu m) {
    final c = context.vr;
    final r = m.restaurant;
    final sections = [
      for (final s in m.sections)
        MenuSection(
          title: s.title,
          emoji: s.emoji,
          offers: s.offers,
          dishes: _vegOnly ? s.dishes.where((d) => d.foodType == FoodType.veg).toList() : s.dishes,
        ),
    ].where((s) => s.dishes.isNotEmpty).toList();
    for (final s in sections) {
      _sectionKeys.putIfAbsent(s.title, GlobalKey.new);
    }

    return CustomScrollView(slivers: [
      SliverAppBar(
        expandedHeight: 230,
        pinned: true,
        stretch: true,
        backgroundColor: c.card,
        foregroundColor: c.ink,
        surfaceTintColor: c.card,
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: CircleAvatar(
            backgroundColor: c.card,
            child: IconButton(
              tooltip: 'Back',
              icon: Icon(Icons.arrow_back_rounded, color: c.ink, size: 20),
              onPressed: () => Navigator.maybePop(context),
            ),
          ),
        ),
        flexibleSpace: FlexibleSpaceBar(
          collapseMode: CollapseMode.parallax,
          titlePadding: const EdgeInsetsDirectional.only(start: 60, bottom: 14, end: 16),
          title: _CollapsedTitle(name: r.name),
          background: Stack(fit: StackFit.expand, children: [
            RestaurantCover(r, initialSize: 90),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x66000000), Colors.transparent, Color(0xAA0D0E12)],
                  stops: [0, 0.4, 1],
                ),
              ),
            ),
          ]),
        ),
      ),
      SliverToBoxAdapter(child: _InfoCard(restaurant: r)),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Row(children: [
            const VegMark(FoodType.veg, size: 14),
            const SizedBox(width: 8),
            Text('Veg only', style: TextStyle(fontWeight: FontWeight.w700, color: c.ink)),
            const Spacer(),
            Switch(
              value: _vegOnly,
              activeTrackColor: const Color(0xFF16A34A),
              onChanged: (v) => setState(() => _vegOnly = v),
            ),
          ]),
        ),
      ),
      if (sections.length > 1)
        SliverToBoxAdapter(
          child: SizedBox(
            height: 46,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              itemCount: sections.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final s = sections[i];
                return ActionChip(
                  onPressed: () => _jumpTo(s.title),
                  label: Text(s.offers ? '🔥 ${s.title}' : s.title),
                  labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                      color: s.offers ? (c.isDark ? Brand.saffronLight : Food.ember) : c.inkSoft),
                  backgroundColor: s.offers ? c.accentSoft : c.card,
                  side: BorderSide(color: s.offers ? c.accentLine : c.line),
                  shape: const StadiumBorder(),
                );
              },
            ),
          ),
        ),
      if (sections.isEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              _vegOnly ? 'No veg dishes here yet.' : 'The menu is being prepared. Check back soon!',
              textAlign: TextAlign.center,
              style: TextStyle(color: c.muted),
            ),
          ),
        ),
      for (final s in sections) ...[
        SliverToBoxAdapter(key: _sectionKeys[s.title], child: _SectionTitle(section: s)),
        SliverList.separated(
          addRepaintBoundaries: true,
          addAutomaticKeepAlives: false,
          itemCount: s.dishes.length,
          separatorBuilder: (_, _) => Divider(height: 1, indent: 16, endIndent: 16, color: c.line),
          itemBuilder: (_, i) => DishRow(dish: s.dishes[i], etaMin: r.etaMin, onTap: () => showDishSheet(context, s.dishes[i])),
        ),
      ],
      const SliverToBoxAdapter(child: SizedBox(height: 24)),
    ]);
  }
}

class _CollapsedTitle extends StatelessWidget {
  final String name;
  const _CollapsedTitle({required this.name});
  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final settings = context.dependOnInheritedWidgetOfExactType<FlexibleSpaceBarSettings>();
    final t = settings == null
        ? 1.0
        : ((settings.maxExtent - settings.currentExtent) / (settings.maxExtent - settings.minExtent)).clamp(0.0, 1.0);
    return Opacity(
      opacity: t > 0.8 ? (t - 0.8) * 5 : 0,
      child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: TextStyle(color: c.ink, fontWeight: FontWeight.w800, fontSize: 17)),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final Restaurant restaurant;
  const _InfoCard({required this.restaurant});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final r = restaurant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.name,
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: c.ink, height: 1.15, letterSpacing: -0.5)),
              if (r.cuisines != null) ...[
                const SizedBox(height: 4),
                Text(r.cuisines!, style: TextStyle(fontSize: 13, color: c.muted, fontWeight: FontWeight.w500)),
              ],
            ]),
          ),
          const SizedBox(width: 10),
          RatingPill(r.rating),
        ]),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.line)),
          child: Row(children: [
            _fact(context, Icons.schedule_rounded, r.eta, 'delivery', color: c.ink),
            _divider(context),
            _fact(context, r.open ? Icons.check_circle_rounded : Icons.do_not_disturb_on_rounded, r.open ? 'Open' : 'Closed',
                r.open ? 'now' : 'right now',
                color: r.open ? Food.leaf : Brand.danger),
            if (r.pureVeg) ...[
              _divider(context),
              _fact(context, Icons.eco_rounded, 'Pure veg', 'kitchen', color: Food.leaf),
            ],
          ]),
        ),
        if (!r.open) ...[
          const SizedBox(height: 12),
          NoticeBox(
            text: "This restaurant isn't taking orders right now. You can browse the menu and order when it opens.",
            icon: Icons.nightlight_round,
            fg: Brand.warning,
            bg: c.warningBg,
          ),
        ],
        if (r.offerCount > 0) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(gradient: Food.sunset, borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              const Text('🔥', style: TextStyle(fontSize: 22)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Up to ${r.bestDiscount}% off',
                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900)),
                  Text('on ${r.offerCount} ${r.offerCount == 1 ? 'dish' : 'dishes'}, listed first below',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 12.5)),
                ]),
              ),
            ]),
          ),
        ],
        if (r.address != null) ...[
          const SizedBox(height: 12),
          Row(children: [
            Icon(Icons.place_outlined, size: 16, color: c.muted),
            const SizedBox(width: 6),
            Expanded(child: Text(r.address!, style: TextStyle(fontSize: 12.5, color: c.muted))),
          ]),
        ],
        if (r.menuPdfUrl != null && r.menuPdfUrl!.isNotEmpty) ...[
          const SizedBox(height: 12),
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              final uri = Uri.tryParse(r.menuPdfUrl!);
              if (uri != null) launchUrl(uri, mode: LaunchMode.externalApplication);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.line),
              ),
              child: Row(children: [
                const Icon(Icons.picture_as_pdf_rounded, size: 18, color: Food.flame),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Full Menu PDF', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: c.ink)),
                      Text('Tap to view uploaded restaurant menu', style: TextStyle(fontSize: 11.5, color: c.muted)),
                    ],
                  ),
                ),
                Icon(Icons.open_in_new_rounded, size: 16, color: c.muted),
              ]),
            ),
          ),
        ],
      ]),
    );
  }

  Widget _fact(BuildContext context, IconData icon, String value, String label, {required Color color}) => Expanded(
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 5),
            Flexible(
              child: Text(value,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: color)),
            ),
          ]),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 11, color: context.vr.muted)),
        ]),
      );

  Widget _divider(BuildContext context) => Container(width: 1, height: 28, color: context.vr.line);
}

class _SectionTitle extends StatelessWidget {
  final MenuSection section;
  const _SectionTitle({required this.section});
  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final s = section;
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: c.surface, width: 8))),
      child: Row(children: [
        if (s.offers)
          ShaderMask(
            shaderCallback: (r) => Food.sunset.createShader(r),
            child: Text('🔥 ${s.title}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -0.2)),
          )
        else
          Text(s.emoji == null ? s.title : '${s.emoji}  ${s.title}',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: c.ink, letterSpacing: -0.2)),
        const SizedBox(width: 8),
        Text('${s.dishes.length}', style: TextStyle(fontSize: 13, color: c.faint, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

class _CartBar extends ConsumerWidget {
  final int restaurantId;
  const _CartBar({required this.restaurantId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(cartProvider.select((cState) {
      final items = cState.valueOrNull?.items.where((i) => i.shopId == restaurantId);
      if (items == null) return (count: 0, total: 0.0);
      var count = 0;
      var total = 0.0;
      for (final i in items) {
        count += i.quantity;
        total += i.sellingPrice * i.quantity;
      }
      return (count: count, total: total);
    }));
    if (summary.count == 0) return const SizedBox.shrink();
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Material(
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: const BoxDecoration(gradient: Food.sunset),
            child: InkWell(
              onTap: () => context.push('/cart'),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                child: Row(children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text('${summary.count} ${summary.count == 1 ? 'item' : 'items'} added',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12.5)),
                    Text(rupees(summary.total), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17)),
                  ]),
                  const Spacer(),
                  const Text('View cart', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
                  const SizedBox(width: 6),
                  const Icon(Icons.arrow_forward_rounded, color: Colors.white),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

void showDishSheet(BuildContext context, Dish d) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (_) => _DishSheetBody(dish: d),
    );

class _DishSheetBody extends ConsumerStatefulWidget {
  final Dish dish;
  const _DishSheetBody({required this.dish});

  @override
  ConsumerState<_DishSheetBody> createState() => _DishSheetBodyState();
}

class _DishSheetBodyState extends ConsumerState<_DishSheetBody> {
  DishSize? _selectedSize;

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final d = widget.dish;
    final sel = _selectedSize;
    final double displayPrice = sel != null ? sel.price : (d.hasSizes ? d.startingPrice : d.price);
    final double displayMrp = sel != null ? sel.mrp : d.mrp;
    final int displayDiscount = sel != null ? sel.discountPercent : d.discountPercent;
    final bool displayOffer = displayDiscount > 0 && displayMrp > displayPrice;
    final int qty = ref.watch(cartProvider.select((s) {
      final items = s.valueOrNull?.items ?? const [];
      if (sel != null) {
        return items.where((i) => i.shopProductId == d.listingId && i.variantId == sel.id).firstOrNull?.quantity ?? 0;
      }
      return items.where((i) => i.shopProductId == d.listingId).fold<int>(0, (a, i) => a + i.quantity);
    }));

    return SafeArea(
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
            child: AspectRatio(
              aspectRatio: 16 / 10,
              child: FoodImage(d.imageUrl, iconSize: 60, cacheWidth: 760, cacheHeight: 480),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                VegMark(d.foodType),
                if (sel != null ? displayOffer : d.onOffer) ...[
                  const SizedBox(width: 8),
                  OfferTag('${sel == null && d.hasSizes ? 'UP TO ' : ''}$displayDiscount% OFF'),
                ],
              ]),
              const SizedBox(height: 8),
              Text(d.name, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: c.ink, letterSpacing: -0.3)),
              if (d.description != null) ...[
                const SizedBox(height: 6),
                Text(d.description!, style: TextStyle(fontSize: 14, color: c.muted, height: 1.5)),
              ],
              if (d.hasSizes) ...[
                const SizedBox(height: 14),
                Text('Select size', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: c.muted)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final z in d.sizes)
                      ChoiceChip(
                        label: Text(z.available ? '${z.name} · ${rupees(z.price)}' : '${z.name} (Sold out)'),
                        selected: sel?.id == z.id,
                        onSelected: z.available ? (_) => setState(() => _selectedSize = z) : null,
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              Row(children: [
                Text(
                  sel == null && d.hasSizes ? 'From ${rupees(displayPrice)}' : rupees(displayPrice),
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: c.ink),
                ),
                if (displayOffer) ...[
                  const SizedBox(width: 8),
                  Text(rupees(displayMrp), style: TextStyle(fontSize: 15, color: c.faint, decoration: TextDecoration.lineThrough)),
                ],
                const Spacer(),
                DishAddButton(dish: d, selectedSize: sel),
              ]),
              const SizedBox(height: 14),
              SlideToAddCartControl(
                isAvailable: sel != null ? (d.orderable && sel.available) : d.orderable,
                alreadyInCart: qty > 0,
                fillGradient: Food.sunset,
                onSlideComplete: () async {
                  if (d.hasSizes && sel == null) {
                    showSnack(context, 'Please choose a size first.', error: true);
                    return false;
                  }
                  final err = await ref
                      .read(cartProvider.notifier)
                      .setListingQuantity(d.listingId, qty + 1, variantId: sel?.id);
                  if (!mounted) return err == null;
                  if (err != null) {
                    showSnack(context, err, error: true);
                    return false;
                  }
                  return true;
                },
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
