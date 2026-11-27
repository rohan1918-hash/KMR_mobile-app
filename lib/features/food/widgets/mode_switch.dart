import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/brand.dart';
import '../../home/screens/home_screen.dart' show homeTabProvider;
import '../providers/food_providers.dart';
import 'food_widgets.dart';

/// Grocery | Food: the big switch at the top of the app. The sliding thumb takes
/// the side's colour (violet for groceries, sunset for food).
class ModeSwitch extends ConsumerWidget {
  /// On the food side's dark-warm header: a glassy track.
  final bool onDark;
  const ModeSwitch({super.key, this.onDark = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(appModeProvider);
    final food = mode == AppMode.food;

    void select(AppMode m) {
      if (m == mode) return;
      ref.read(appModeProvider.notifier).set(m);
      ref.read(homeTabProvider.notifier).state = 0;   // each side opens on its home
    }

    return Container(
      height: 52,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: onDark ? Colors.white.withValues(alpha: .16) : Brand.lavender,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: onDark ? Colors.white.withValues(alpha: .22) : Brand.lavenderLine),
      ),
      child: LayoutBuilder(builder: (context, c) {
        final half = c.maxWidth / 2;
        return Stack(children: [
          AnimatedPositioned(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutBack,
            left: food ? half : 0,
            top: 0,
            bottom: 0,
            width: half,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              decoration: BoxDecoration(
                gradient: food ? Food.sunset : Brand.button,
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: (food ? Food.flame : Brand.violet).withValues(alpha: .35),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
            ),
          ),
          Row(children: [
            _segment('Grocery', Icons.shopping_basket_rounded, !food, () => select(AppMode.grocery)),
            _segment('Food', Icons.restaurant_rounded, food, () => select(AppMode.food)),
          ]),
        ]);
      }),
    );
  }

  Widget _segment(String label, IconData icon, bool selected, VoidCallback onTap) {
    final fg = selected ? Colors.white : (onDark ? Colors.white.withValues(alpha: .85) : Brand.inkSoft);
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
              Icon(icon, size: 19, color: fg),
              const SizedBox(width: 7),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                style: TextStyle(
                  fontFamily: Brand.font,
                  fontSize: 15,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: fg,
                  letterSpacing: selected ? .1 : 0,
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
