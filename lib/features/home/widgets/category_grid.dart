import 'package:flutter/material.dart';
import '../../auth/models/home_model.dart';
import '../../../core/constants/app_colors.dart';

/// Horizontal strip of category chips — used on the home tab.
class CategoryChipRow extends StatelessWidget {
  final List<CategoryModel> categories;
  final void Function(CategoryModel)? onTap;

  const CategoryChipRow({
    super.key,
    required this.categories,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 82,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: categories.length,
        itemBuilder: (_, i) {
          final cat = categories[i];
          return _CategoryChip(category: cat, onTap: () => onTap?.call(cat));
        },
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final CategoryModel category;
  final VoidCallback  onTap;

  const _CategoryChip({required this.category, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final bg = _hexColor(category.colorHex)?.withValues(alpha: 0.15) ??
        const Color(0xFFF0F0F0);
    final iconColor =
        _hexColor(category.colorHex) ?? AppColors.primary;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 64,
        margin: const EdgeInsets.only(right: 10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: bg,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: category.emoji != null
                    ? Text(category.emoji!,
                        style: const TextStyle(fontSize: 22))
                    : Icon(Icons.category_outlined,
                        color: iconColor, size: 22),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              category.name,
              style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.textDark,
                  fontWeight: FontWeight.w500),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Color? _hexColor(String? hex) {
    if (hex == null || hex.isEmpty) return null;
    try {
      return Color(int.parse(hex.replaceFirst('#', '0xFF')));
    } catch (_) {
      return null;
    }
  }
}

/// Left-sidebar item used on the Categories tab.
class CategorySidebarItem extends StatelessWidget {
  final CategoryModel category;
  final bool          isSelected;
  final VoidCallback  onTap;

  const CategorySidebarItem({
    super.key,
    required this.category,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : const Color(0xFFF3F3F3),
          border: Border(
            left: BorderSide(
              color: isSelected ? AppColors.primary : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              category.emoji ?? '📦',
              style: const TextStyle(fontSize: 22),
            ),
            const SizedBox(height: 5),
            Text(
              category.name,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight:
                    isSelected ? FontWeight.w700 : FontWeight.normal,
                color: isSelected ? AppColors.textDark : AppColors.textGrey,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
