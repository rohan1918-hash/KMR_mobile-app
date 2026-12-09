import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/brand.dart';
import '../../home/screens/home_screen.dart' show homeTabProvider;
import '../providers/food_providers.dart';
import 'food_widgets.dart';

/// Grocery | Food: top switch styled in Obsidian & Golden Saffron (and Sunset Flame for Food).
class ModeSwitch extends ConsumerWidget {
  final bool onDark;
  const ModeSwitch({super.key, this.onDark = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.vr;
    final mode = ref.watch(appModeProvider);
    final food = mode == AppMode.food;

    void select(AppMode m) {
      if (m == mode) return;
      ref.read(appModeProvider.notifier).set(m);
      ref.read(homeTabProvider.notifier).state = 0;
    }

    return Container(
      height: 44,
      padding: const EdgeInsets.all(3.5),
      decoration: BoxDecoration(
        color: onDark ? Colors.white.withValues(alpha: 0.14) : c.accentTile,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: onDark ? Colors.white.withValues(alpha: 0.24) : c.line.withValues(alpha: 0.85),
          width: 0.85,
        ),
      ),
      child: LayoutBuilder(builder: (context, constraints) {
        final half = constraints.maxWidth / 2;
        return Stack(children: [
          AnimatedPositioned(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            left: food ? half : 0,
            top: 0,
            bottom: 0,
            width: half,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              decoration: BoxDecoration(
                gradient: food ? Food.sunset : (c.isDark ? Brand.buttonDark : Brand.button),
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: (food ? Food.flame : c.actionDeep).withValues(alpha: 0.26),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
            ),
          ),
          Row(children: [
            _segment(context, 'Grocery', Icons.shopping_basket_rounded, !food, () => select(AppMode.grocery)),
            _segment(context, 'Food', Icons.restaurant_rounded, food, () => select(AppMode.food)),
          ]),
        ]);
      }),
    );
  }

  Widget _segment(BuildContext context, String label, IconData icon, bool selected, VoidCallback onTap) {
    final c = context.vr;
    const selectedFg = Colors.white;
    final unselectedFg = onDark ? Colors.white.withValues(alpha: 0.88) : c.inkSoft;
    final fg = selected ? selectedFg : unselectedFg;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: '$label${selected ? ', selected' : ''}',
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Center(
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 17, color: fg),
              const SizedBox(width: 6),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 180),
                style: TextStyle(
                  fontFamily: Brand.font,
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: fg,
                ),
                child: Text(label),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
