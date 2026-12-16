import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/api_error.dart';
import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../cart/providers/cart_provider.dart';
import '../../home/screens/home_screen.dart' show homeTabProvider;
import '../models/food_models.dart';
import '../providers/food_providers.dart';
import '../widgets/food_widgets.dart';

/// One restaurant: cover photo, details, then the menu — "On offer" first (biggest
/// discount on top), then each kind of dish. A bar at the bottom shows what's in the
/// cart from this restaurant.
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
    if (ctx != null)
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
  }

  @override
  Widget build(BuildContext context) {
    final menu = ref.watch(restaurantMenuProvider(widget.restaurantId));
    return Scaffold(
      backgroundColor: Colors.white,
      body: menu.when(
        loading: () =>
            const Center(child: CircularProgressIndicator(color: Food.flame)),
        error: (e, _) => SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: BackButton(onPressed: () => Navigator.maybePop(context)),
              ),
              Expanded(
                child: EmptyState(
                  icon: Icons.restaurant_rounded,
                  title: 'Couldn\'t open this restaurant',
                  message: apiMessage(e),
                  actionLabel: 'Retry',
                  onAction: () => ref.invalidate(
                    restaurantMenuProvider(widget.restaurantId),
                  ),
                ),
              ),
            ],
          ),
        ),
        data: (m) => _body(m),
      ),
      bottomNavigationBar: _CartBar(restaurantId: widget.restaurantId),
    );
  }

  Widget _body(RestaurantMenu m) {
    final r = m.restaurant;
    final sections = [
      for (final s in m.sections)
        MenuSection(
          title: s.title,
          emoji: s.emoji,
          offers: s.offers,
          dishes: _vegOnly
              ? s.dishes.where((d) => d.foodType == FoodType.veg).toList()
              : s.dishes,
        ),
    ].where((s) => s.dishes.isNotEmpty).toList();
    for (final s in sections) {
      _sectionKeys.putIfAbsent(s.title, GlobalKey.new);
    }

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 230,
          pinned: true,
          stretch: true,
          backgroundColor: Colors.white,
          foregroundColor: Brand.ink,
          surfaceTintColor: Colors.white,
          leading: Padding(
            padding: const EdgeInsets.all(8),
            child: CircleAvatar(
              backgroundColor: Colors.white,
              child: IconButton(
                tooltip: 'Back',
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: Brand.ink,
                  size: 20,
                ),
                onPressed: () => Navigator.maybePop(context),
              ),
            ),
          ),
          flexibleSpace: FlexibleSpaceBar(
            collapseMode: CollapseMode.parallax,
            titlePadding: const EdgeInsetsDirectional.only(
              start: 60,
              bottom: 14,
              end: 16,
            ),
            title: _CollapsedTitle(name: r.name),
            background: Stack(
              fit: StackFit.expand,
              children: [
                RestaurantCover(r, initialSize: 90),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x66000000),
                        Colors.transparent,
                        Color(0x99000000),
                      ],
                      stops: [0, .4, 1],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(child: _InfoCard(restaurant: r)),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Row(
              children: [
                const VegMark(FoodType.veg, size: 14),
                const SizedBox(width: 8),
                const Text(
                  'Veg only',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Brand.ink,
                  ),
                ),
                const Spacer(),
                Switch(
                  value: _vegOnly,
                  activeTrackColor: const Color(0xFF16A34A),
                  onChanged: (v) => setState(() => _vegOnly = v),
                ),
              ],
            ),
          ),
        ),
        if (sections.length > 1)
          SliverToBoxAdapter(
            child: SizedBox(
              height: 46,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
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
                      color: s.offers ? Food.ember : Brand.inkSoft,
                    ),
                    backgroundColor: s.offers ? Food.cream : Colors.white,
                    side: BorderSide(color: s.offers ? Food.peach : Brand.line),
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
                _vegOnly
                    ? 'No veg dishes here yet.'
                    : 'The menu is being prepared. Check back soon!',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Brand.muted),
              ),
            ),
          ),
        for (final s in sections) ...[
          SliverToBoxAdapter(
            key: _sectionKeys[s.title],
            child: _SectionTitle(section: s),
          ),
          SliverList.separated(
            itemCount: s.dishes.length,
            separatorBuilder: (_, _) => const Divider(
              height: 1,
              indent: 16,
              endIndent: 16,
              color: Brand.line,
            ),
            itemBuilder: (_, i) => DishRow(
              dish: s.dishes[i],
              onTap: () => showDishSheet(context, s.dishes[i]),
            ),
          ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}

class _CollapsedTitle extends StatelessWidget {
  final String name;
  const _CollapsedTitle({required this.name});
  @override
  Widget build(BuildContext context) {
    final settings = context
        .dependOnInheritedWidgetOfExactType<FlexibleSpaceBarSettings>();
    final t = settings == null
        ? 1.0
        : ((settings.maxExtent - settings.currentExtent) /
                  (settings.maxExtent - settings.minExtent))
              .clamp(0.0, 1.0);
    return Opacity(
      opacity: t > .8 ? (t - .8) * 5 : 0,
      child: Text(
        name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Brand.ink,
          fontWeight: FontWeight.w800,
          fontSize: 17,
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final Restaurant restaurant;
  const _InfoCard({required this.restaurant});

  @override
  Widget build(BuildContext context) {
    final r = restaurant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.name,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: Brand.ink,
                        height: 1.15,
                        letterSpacing: -.5,
                      ),
                    ),
                    if (r.cuisines != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        r.cuisines!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Brand.muted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(children: [RatingPill(r.rating)]),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Brand.page,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Brand.line),
            ),
            child: Row(
              children: [
                _fact(Icons.schedule_rounded, r.eta, 'delivery'),
                _divider(),
                _fact(
                  r.open
                      ? Icons.check_circle_rounded
                      : Icons.do_not_disturb_on_rounded,
                  r.open ? 'Open' : 'Closed',
                  r.open ? 'now' : 'right now',
                  color: r.open ? Food.leaf : Brand.danger,
                ),
                if (r.pureVeg) ...[
                  _divider(),
                  _fact(
                    Icons.eco_rounded,
                    'Pure veg',
                    'kitchen',
                    color: Food.leaf,
                  ),
                ],
              ],
            ),
          ),
          if (!r.open) ...[
            const SizedBox(height: 12),
            const NoticeBox(
              text: 'This restaurant isn\'t taking orders right now. You can browse the menu and order when it opens.',
              icon: Icons.nightlight_round,
              fg: Brand.warning,
              bg: Brand.warningBg,
            ),
          ],
          if (r.offerCount > 0) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: Food.sunset,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Text('🔥', style: TextStyle(fontSize: 22)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Up to ${r.bestDiscount}% off',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          'on ${r.offerCount} ${r.offerCount == 1 ? 'dish' : 'dishes'}, listed first below',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: .9),
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (r.address != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.place_outlined, size: 16, color: Brand.muted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    r.address!,
                    style: const TextStyle(fontSize: 12.5, color: Brand.muted),
                  ),
                ),
              ],
            ),
          ],
          if (r.menuPdfUrl != null) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => launchUrl(
                Uri.parse(r.menuPdfUrl!),
                mode: LaunchMode.externalApplication,
              ),
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: const Text('View menu PDF'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _fact(
    IconData icon,
    String value,
    String label, {
    Color color = Brand.ink,
  }) => Expanded(
    child: Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                  color: color,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 11, color: Brand.muted)),
      ],
    ),
  );

  Widget _divider() => Container(width: 1, height: 28, color: Brand.line);
}

class _SectionTitle extends StatelessWidget {
  final MenuSection section;
  const _SectionTitle({required this.section});
  @override
  Widget build(BuildContext context) {
    final s = section;
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Brand.page, width: 8)),
      ),
      child: Row(
        children: [
          if (s.offers)
            ShaderMask(
              shaderCallback: (r) => Food.sunset.createShader(r),
              child: Text(
                '🔥 ${s.title}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: -.2,
                ),
              ),
            )
          else
            Text(
              s.emoji == null ? s.title : '${s.emoji}  ${s.title}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: Brand.ink,
                letterSpacing: -.2,
              ),
            ),
          const SizedBox(width: 8),
          Text(
            '${s.dishes.length}',
            style: const TextStyle(
              fontSize: 13,
              color: Brand.faint,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// What's in the cart from this restaurant, and the way to it.
class _CartBar extends ConsumerWidget {
  final int restaurantId;
  const _CartBar({required this.restaurantId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider).valueOrNull;
    final items =
        cart?.items.where((i) => i.shopId == restaurantId).toList() ?? const [];
    if (items.isEmpty) return const SizedBox.shrink();
    final count = items.fold<int>(0, (n, i) => n + i.quantity);
    final total = items.fold<double>(
      0,
      (t, i) => t + i.sellingPrice * i.quantity,
    );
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
              onTap: () {
                ref.read(homeTabProvider.notifier).state = 2; // the Cart tab
                context.go('/home');
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$count ${count == 1 ? 'item' : 'items'} added',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                        Text(
                          rupees(total),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 17,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    const Text(
                      'View cart',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A dish up close: big photo, description and ADD.
void showDishSheet(BuildContext context, Dish d) => showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  showDragHandle: false,
  backgroundColor: Colors.white,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
  ),
  builder: (ctx) => SafeArea(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          child: AspectRatio(
            aspectRatio: 16 / 10,
            child: FoodImage(d.imageUrl, iconSize: 60),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  VegMark(d.foodType),
                  if (d.onOffer) ...[
                    const SizedBox(width: 8),
                    OfferTag('${d.discountPercent}% OFF'),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Text(
                d.name,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  color: Brand.ink,
                  letterSpacing: -.3,
                ),
              ),
              if (d.description != null) ...[
                const SizedBox(height: 6),
                Text(
                  d.description!,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Brand.muted,
                    height: 1.5,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Text(
                    rupees(d.price),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Brand.ink,
                    ),
                  ),
                  if (d.onOffer) ...[
                    const SizedBox(width: 8),
                    Text(
                      rupees(d.mrp),
                      style: const TextStyle(
                        fontSize: 15,
                        color: Brand.faint,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  ],
                  const Spacer(),
                  DishAddButton(dish: d),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  ),
);
