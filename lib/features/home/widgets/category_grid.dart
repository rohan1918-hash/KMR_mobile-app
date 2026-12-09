import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../auth/models/home_model.dart';

/// Material icon for a category name, so tiles look right even without images.
IconData categoryIcon(String name) {
  final n = name.toLowerCase();
  if (n == 'all') return Icons.apps_rounded;
  if (n.contains('grocery')) return Icons.shopping_basket_rounded;
  if (n.contains('masala') || n.contains('dry fruit')) return Icons.grain_rounded;
  if (n.contains('fruit') || n.contains('vegetable')) return Icons.eco_rounded;
  if (n.contains('oil') || n.contains('ghee')) return Icons.water_drop_rounded;
  if (n.contains('breakfast') || n.contains('sauce')) return Icons.breakfast_dining_rounded;
  if (n.contains('packaged')) return Icons.lunch_dining_rounded;
  if (n.contains('biscuit') || n.contains('cookie')) return Icons.cookie_rounded;
  if (n.contains('sweet') || n.contains('chocolate')) return Icons.cake_rounded;
  if (n.contains('ice cream') || n.contains('frozen')) return Icons.icecream_rounded;
  if (n.contains('tea') || n.contains('coffee')) return Icons.emoji_food_beverage_rounded;
  if (n.contains('hair')) return Icons.content_cut_rounded;
  if (n.contains('skin') || n.contains('bath') || n.contains('body')) return Icons.soap_rounded;
  if (n.contains('oral')) return Icons.clean_hands_rounded;
  if (n.contains('groom')) return Icons.face_retouching_natural_rounded;
  if (n.contains('feminine')) return Icons.favorite_rounded;
  if (n.contains('baby')) return Icons.child_friendly_rounded;
  if (n.contains('pharmacy') || n.contains('wellness')) return Icons.medication_rounded;
  if (n.contains('first aid')) return Icons.medical_services_rounded;
  if (n.contains('health')) return Icons.monitor_heart_rounded;
  if (n.contains('pooja')) return Icons.local_florist_rounded;
  if (n.contains('stationery')) return Icons.edit_rounded;
  if (n.contains('pet')) return Icons.pets_rounded;
  if (n.contains('household')) return Icons.cleaning_services_rounded;
  if (n.contains('snacks & drinks')) return Icons.fastfood_rounded;
  if (n.contains('electronic') || n.contains('headphone') || n.contains('audio')) return Icons.headphones_rounded;
  if (n.contains('mobile') || n.contains('phone')) return Icons.smartphone_rounded;
  if (n.contains('laptop') || n.contains('computer')) return Icons.laptop_mac_rounded;
  if (n.contains('fashion') || n.contains('cloth') || n.contains('apparel')) return Icons.checkroom_rounded;
  if (n.contains('home') || n.contains('furniture') || n.contains('decor')) return Icons.home_rounded;
  if (n.contains('beauty') || n.contains('personal')) return Icons.spa_rounded;
  if (n.contains('sport') || n.contains('fitness')) return Icons.directions_run_rounded;
  if (n.contains('appliance') || n.contains('kitchen')) return Icons.kitchen_rounded;
  if (n.contains('dairy') || n.contains('egg')) return Icons.egg_alt_rounded;
  if (n.contains('beverage') || n.contains('drink')) return Icons.local_cafe_rounded;
  if (n.contains('snack')) return Icons.cookie_rounded;
  if (n.contains('clean')) return Icons.cleaning_services_rounded;
  if (n.contains('staple') || n.contains('atta') || n.contains('rice')) return Icons.rice_bowl_rounded;
  if (n.contains('toy') || n.contains('kid')) return Icons.toys_rounded;
  if (n.contains('book')) return Icons.menu_book_rounded;
  if (n.contains('watch')) return Icons.watch_rounded;
  return Icons.category_rounded;
}

/// Horizontal row of Saffron-tinted category tiles on the home tab.
class CategoryChipRow extends StatelessWidget {
  final List<CategoryModel> categories;
  final void Function(CategoryModel)? onTap;
  const CategoryChipRow({super.key, required this.categories, this.onTap});

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 4),
        itemBuilder: (_, i) {
          final cat = categories[i];
          final tint = hexColor(cat.colorHex);
          return IconTile(
            label: cat.name,
            labelLines: 2,
            tint: tint,
            onTap: () => onTap?.call(cat),
            child: CategoryGlyph(category: cat, size: 26, color: tint),
          );
        },
      ),
    );
  }
}

/// Category image, or a matching icon when there's no image.
class CategoryGlyph extends StatelessWidget {
  final CategoryModel category;
  final double size;
  final Color? color;
  const CategoryGlyph({super.key, required this.category, this.size = 26, this.color});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final url = category.imageUrl;
    final fallbackColor = color ?? c.accentDeep;
    // Seeded placeholder photos (picsum) aren't real category art — use icons instead.
    if (url != null && url.isNotEmpty && !url.contains('picsum.photos')) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: CachedNetworkImage(
          imageUrl: url,
          width: size * 1.5,
          height: size * 1.5,
          fit: BoxFit.cover,
          errorWidget: (_, _, _) => Icon(categoryIcon(category.name), color: fallbackColor, size: size),
        ),
      );
    }
    return Icon(categoryIcon(category.name), color: fallbackColor, size: size);
  }
}

/// Left-sidebar item used on the Categories tab.
class CategorySidebarItem extends StatelessWidget {
  final CategoryModel category;
  final bool isSelected;
  final VoidCallback onTap;
  final IconData? icon;
  const CategorySidebarItem({super.key, required this.category, required this.isSelected, required this.onTap, this.icon});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return InkWell(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: isSelected ? c.card : Colors.transparent,
          border: Border(left: BorderSide(color: isSelected ? c.actionAccent : Colors.transparent, width: 3)),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isSelected ? (c.isDark ? Brand.obsidianAction : Brand.obsidianAction) : c.accentTile,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: isSelected ? c.actionAccent.withValues(alpha: 0.65) : c.line.withValues(alpha: 0.7), width: 0.85),
            ),
            alignment: Alignment.center,
            child: icon != null
                ? Icon(icon, size: 21, color: isSelected ? (c.isDark ? Brand.saffronLight : Colors.white) : c.muted)
                : CategoryGlyph(category: category, size: 22, color: isSelected ? Brand.saffronLight : c.muted),
          ),
          const SizedBox(height: 5),
          Text(
            category.name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              height: 1.2,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? c.ink : c.muted,
            ),
          ),
        ]),
      ),
    );
  }
}
