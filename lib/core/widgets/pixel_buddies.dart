import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/brand.dart';

enum PixelBuddyKind {
  cartBuddy,
  pizzaBuddy,
  scooterBuddy,
  searchBuddy;

  String get displayName => switch (this) {
        cartBuddy => 'Tote Pixie',
        pizzaBuddy => 'Slice Pixie',
        scooterBuddy => 'Rush Pixie',
        searchBuddy => 'Scout Pixie',
      };

  IconData get badgeIcon => switch (this) {
        cartBuddy => Icons.shopping_basket_rounded,
        pizzaBuddy => Icons.local_fire_department_rounded,
        scooterBuddy => Icons.bolt_rounded,
        searchBuddy => Icons.manage_search_rounded,
      };

  List<String> get quips => switch (this) {
        cartBuddy => const [
            'Tap & fill me up with valley goodies!',
            'Saffron, honey & crisp apples—ready when you are ✨',
            'Zero squished tomatoes under my watch 🍅',
            'Psst… check deals for hidden bundle steals!',
            'Slide-to-add feels dangerously smooth, right?',
            'Happy tote = happy doorstep haul 🛍️',
            'Standing by for your next favorite pick!',
          ],
        pizzaBuddy => const [
            'Extra cheese, golden crust, zero regrets 🍕',
            'Fresh out of the valley oven for you!',
            'Wazwan or pizza tonight? Why not both 🔥',
            'Tap any dish to customize sizes & freebies!',
            'Chefs are spinning fresh dough right now 🧀',
            'Best paired with something chilled 🥤',
            'Hot from the kitchen—handle with care!',
          ],
        scooterBuddy => const [
            'Beep beep! Zooming across the valley 🛵',
            'Helmet strapped, shortcuts mapped ⚡️',
            'Smooth glide enabled—zero lag ahead!',
            'No mountain road slows this pixie down',
            'From local shops straight to your gate ✨',
            'Fast, warm, and handled with love!',
            'See you at the doorstep in minutes!',
          ],
        searchBuddy => const [
            'Ask me for anything—I sniff out deals ✨',
            'Type just two letters and watch me sprint!',
            'Hidden gems? Always on my radar 🌿',
            'I know where the crispiest snacks hide 👀',
            'Try sorting by discount for pure gold!',
            'Exploring every aisle across the valley!',
            'Fresh arrivals spotted—go take a peek!',
          ],
      };
}

/// High-craft shaded 16×16 retro Pixel Buddy mascot rendered via crisp
/// integer-snapped Canvas pixels — ported 1:1 from `ValleyRush_Ios`.
class PixelBuddyView extends StatefulWidget {
  final PixelBuddyKind kind;
  final double size;
  final bool? interactive;

  const PixelBuddyView({
    super.key,
    required this.kind,
    this.size = 56,
    this.interactive,
  });

  @override
  State<PixelBuddyView> createState() => _PixelBuddyViewState();
}

class _PixelBuddyViewState extends State<PixelBuddyView> with SingleTickerProviderStateMixin {
  late final AnimationController _tapCtrl;
  int _frameIndex = 0;
  int? _lastQuipIndex;
  OverlayEntry? _quipEntry;
  Timer? _dismissTimer;

  bool get _isInteractive => widget.interactive ?? (widget.size >= 26);

  @override
  void initState() {
    super.initState();
    _tapCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  void _removeQuip() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    _quipEntry?.remove();
    _quipEntry = null;
  }

  @override
  void deactivate() {
    _removeQuip();
    super.deactivate();
  }

  @override
  void dispose() {
    _removeQuip();
    _tapCtrl.dispose();
    super.dispose();
  }

  void _triggerTap() {
    if (!_isInteractive) return;
    HapticFeedback.selectionClick();
    setState(() => _frameIndex = (_frameIndex + 1) % 4);
    _tapCtrl.forward(from: 0);
    _showQuipBubble();
  }

  void _showQuipBubble() {
    _dismissTimer?.cancel();
    _quipEntry?.remove();
    _quipEntry = null;

    final pool = widget.kind.quips;
    final candidates = [for (var i = 0; i < pool.length; i++) if (i != _lastQuipIndex) i];
    final picked = candidates[math.Random().nextInt(candidates.length)];
    _lastQuipIndex = picked;
    final quip = pool[picked];

    final box = context.findRenderObject() as RenderBox?;
    final overlay = Overlay.maybeOf(context);
    if (box == null || overlay == null) return;
    final offset = box.localToGlobal(Offset.zero);
    final size = box.size;
    final mq = MediaQuery.of(context);
    final screenW = mq.size.width;
    final screenH = mq.size.height;
    final left = (offset.dx + size.width / 2 - 125).clamp(16.0, math.max(16.0, screenW - 266)).toDouble();
    final showBelow = offset.dy < mq.padding.top + 110;
    final rawTop = showBelow ? (offset.dy + size.height + 8) : (offset.dy - 78);
    final top = rawTop.clamp(mq.padding.top + 8, math.max(mq.padding.top + 8, screenH - mq.padding.bottom - 96)).toDouble();

    final entry = OverlayEntry(
      builder: (ctx) {
        final c = ctx.vr;
        return Positioned(
          left: left,
          top: top,
          width: 250,
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: c.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: c.actionAccent.withValues(alpha: 0.35)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: c.isDark ? 0.42 : 0.14),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: const BoxDecoration(color: Color(0xFF13161D), shape: BoxShape.circle),
                    child: Icon(widget.kind.badgeIcon, size: 13, color: const Color(0xFFF2BC5E)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.kind.displayName,
                          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: c.actionAccent, letterSpacing: 0.3),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          quip,
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.ink, height: 1.25),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    overlay.insert(entry);
    _quipEntry = entry;
    _dismissTimer = Timer(const Duration(milliseconds: 2400), () {
      _quipEntry?.remove();
      _quipEntry = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.vr.isDark;
    final frames = _framesFor(widget.kind);
    return Semantics(
      label: widget.kind.displayName,
      button: _isInteractive,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _isInteractive ? _triggerTap : null,
        child: AnimatedBuilder(
          animation: _tapCtrl,
          builder: (_, _) {
            final t = _tapCtrl.value;
            final jump = -7.0 * math.sin(t * math.pi);
            final scale = 1.0 + 0.16 * math.sin(t * math.pi);
            final tilt = 0.11 * math.sin(t * math.pi * 2);
            return Transform.translate(
              offset: Offset(0, jump),
              child: Transform.rotate(
                angle: tilt,
                child: Transform.scale(
                  scale: scale,
                  child: SizedBox(
                    width: widget.size,
                    height: widget.size,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        CustomPaint(
                          size: Size.square(widget.size),
                          painter: _PixelBuddyPainter(
                            grid: frames[_frameIndex],
                            frameIndex: _frameIndex,
                            isDark: isDark,
                          ),
                        ),
                        if (t > 0.05 && t < 0.95)
                          for (var i = 0; i < 4; i++)
                            Transform.translate(
                              offset: Offset(
                                math.cos((i * 90 + 45) * math.pi / 180) * math.max(widget.size * 0.56, 18),
                                math.sin((i * 90 + 45) * math.pi / 180) * math.max(widget.size * 0.56, 18),
                              ),
                              child: Icon(
                                Icons.auto_awesome,
                                size: math.max(8, widget.size * 0.22),
                                color: const Color(0xFFF2BC5E),
                              ),
                            ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PixelBuddyPainter extends CustomPainter {
  final List<String> grid;
  final int frameIndex;
  final bool isDark;

  const _PixelBuddyPainter({
    required this.grid,
    required this.frameIndex,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rows = grid.length;
    final cols = grid.isEmpty ? 16 : grid.first.length;
    final cell = math.max(1.0, (math.min(size.width / cols, size.height / rows)).floorToDouble());
    final drawW = cell * cols;
    final drawH = cell * rows;
    final originX = ((size.width - drawW) / 2).floorToDouble();
    final originY = ((size.height - drawH) / 2).floorToDouble();

    final shadowW = math.max(4.0, drawW * (frameIndex == 2 ? 0.46 : 0.62));
    final shadowH = math.max(2.0, cell * 0.75);
    final shadowRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        ((size.width - shadowW) / 2).floorToDouble(),
        ((size.height + drawH) / 2).floorToDouble() - cell * 0.5,
        shadowW,
        shadowH,
      ),
      Radius.circular(shadowH / 2),
    );
    canvas.drawRRect(
      shadowRect,
      Paint()..color = (isDark ? Colors.black : Brand.ink).withValues(alpha: 0.14),
    );

    final paint = Paint();
    for (var r = 0; r < rows; r++) {
      final row = grid[r];
      for (var c = 0; c < math.min(cols, row.length); c++) {
        final col = _paletteColor(row[c], isDark);
        if (col == null) continue;
        paint.color = col;
        canvas.drawRect(
          Rect.fromLTWH(
            originX + c * cell,
            originY + r * cell,
            cell + 0.4,
            cell + 0.4,
          ),
          paint,
        );
      }
    }
  }

  static Color? _paletteColor(String symbol, bool isDark) => switch (symbol) {
        '.' => null,
        'k' => isDark ? const Color(0xFF101218) : const Color(0xFF161922),
        'b' => isDark ? const Color(0xFFF0B95A) : const Color(0xFFC87A19),
        'd' => isDark ? const Color(0xFFB86D14) : const Color(0xFF8E520A),
        'h' => isDark ? const Color(0xFFFBE5B4) : const Color(0xFFF2C97D),
        'e' => const Color(0xFF14171F),
        'w' => Colors.white,
        'p' => const Color(0xFFFF7B9C),
        'm' => const Color(0xFF181B24),
        's' => const Color(0xFFF5B53F),
        'g' => const Color(0xFFFEF08A),
        'f' => isDark ? const Color(0xFF262B38) : const Color(0xFF1A1D26),
        'c' => const Color(0xFFD97706),
        'a' => const Color(0xFFF59E0B),
        'y' => const Color(0xFFFACC15),
        'r' => const Color(0xFFFF5A36),
        't' => const Color(0xFFE11D48),
        'o' => isDark ? Colors.white.withValues(alpha: 0.62) : const Color(0xFFD4DDE6),
        'v' => isDark ? const Color(0xFFC4C9D4) : const Color(0xFF4C5260),
        'l' => isDark ? const Color(0xFFE5E8F0) : const Color(0xFF9197A6),
        'u' => isDark ? const Color(0xFF6F7687) : const Color(0xFF262A34),
        'n' => isDark ? const Color(0xFFE2A544) : const Color(0xFF9E6816),
        _ => null,
      };

  @override
  bool shouldRepaint(covariant _PixelBuddyPainter oldDelegate) =>
      oldDelegate.frameIndex != frameIndex || oldDelegate.isDark != isDark || oldDelegate.grid != grid;
}

List<List<String>> _framesFor(PixelBuddyKind kind) => switch (kind) {
      PixelBuddyKind.cartBuddy => const [
          [
            '.....kkkkkk.....',
            '....khhhhhhk....',
            '....kh....hk....',
            '..kkbbbbbbbbkk..',
            '.khhbbbbbbbbhhk.',
            '.kbbbbbbbbbbbbk.',
            '.kbkeekbbkeekbk.',
            '.kbkeekbbkeekbk.',
            '.kbppbbmmbbppbk.',
            '.kbbbbbbbbbbbbk.',
            '..kddddddddddk..',
            '..kddddsdddddk..',
            '...kkbb..bbkk...',
            '....kff..ffk....',
            '.....kk..kk.....',
            '................',
          ],
          [
            's....kkkkkk....s',
            '....khhhhhhk....',
            '....kh....hk....',
            '.kkkbbbbbbbbkkk.',
            'khhhbbbbbbbbhhhk',
            '.kbbbbbbbbbbbbk.',
            '.kbkwwkbbkwwkbk.',
            '.kbkbbkbbkbbkbk.',
            '.kbppmmmmmmppbk.',
            '.kbbbbbbbbbbbbk.',
            '..kddddddddddk..',
            '..kdddsggddddk..',
            '...kkbb..bbkk...',
            '...kff....ffk...',
            '....kk....kk....',
            '................',
          ],
          [
            '.g...kkkkkk...g.',
            '....khhhhhhk....',
            '....kh....hk....',
            '..kkbbbbbbbbkk..',
            '.khhbbbbbbbbhhk.',
            '.kbbbbbbbbbbbbk.',
            '.kbkeekbbkeekbk.',
            '.kbkewkbbkewkbk.',
            '.kbppbbmmbbppbk.',
            '.kbbbbbbbbbbbbk.',
            '..kddddddddddk..',
            '..kddddsdddddk..',
            '...kkbb..bbkk...',
            '....kff..ffk....',
            '.....kk..kk.....',
            '................',
          ],
          [
            '.....kkkkkk.....',
            '.s..khhhhhhk..s.',
            '....kh....hk....',
            '..kkbbbbbbbbkk..',
            '.khhbbbbbbbbhhk.',
            'hkbbbbbbbbbbbbkh',
            '.kbkeekbbkeekbk.',
            '.kbkewkbbkewkbk.',
            '.kbppbbmmbbppbk.',
            '..kddddddddddk..',
            '..kddddddddddk..',
            '...kkbb..bbkk...',
            '...kff....ffk...',
            '....kk....kk....',
            '................',
            '................',
          ],
        ],
      PixelBuddyKind.pizzaBuddy => const [
          [
            '....o......o....',
            '...o........o...',
            '..kkcccccccckk..',
            '.kccaaaaaaaaack.',
            '.kccyyyyyyyycck.',
            '..kyyryyyyryyk..',
            '..kykeekykeeky..',
            '..kyppmmmmmppy..',
            '...kyyyyyyyyk...',
            '...kyyyryyyyk...',
            '....kyyyyyyk....',
            '.....kyyyyk.....',
            '......kyyk......',
            '.....kfkffk.....',
            '.....kk..kk.....',
            '................',
          ],
          [
            '...o........o...',
            '.....o....o.....',
            '..kkcccccccckk..',
            '.kccaaaaaaaaack.',
            '.kccyyyyyyyycck.',
            '..kyyryyyyryyk..',
            '..kykwwkykwwky..',
            '..kyppmmmmppyk..',
            '...kyyyyyyyyk...',
            '...kyyyryyyyk...',
            '....kyyyyyyk....',
            '.....kyyyyk.....',
            '......kyyk......',
            '....kfk..kfk....',
            '.....kk..kk.....',
            '................',
          ],
          [
            '.....o....o.....',
            '....o......o....',
            '..kkcccccccckk..',
            '.kccaaaaaaaaack.',
            '.kccyyyyyyyycck.',
            '..kyyryyyyryyk..',
            '..kykeekykeeky..',
            '..kyppmwmwmppy..',
            '...kyyyyyyyyk...',
            '...kyyyryyyyk...',
            '....kyyyyyyk....',
            '.....kyyyyk.....',
            '......kyyk......',
            '.....kfkffk.....',
            '.....kk..kk.....',
            '................',
          ],
          [
            's......oo......s',
            '...o........o...',
            '..kkcccccccckk..',
            '.kccaaaaaaaaack.',
            '.kccyyyyyyyycck.',
            '..kyyryyyyryyk..',
            '..kykeekykeeky..',
            '..kyppmmmmmppy..',
            '...kyyyyyyyyk...',
            '...kyyyryyyyk...',
            '....kyyyyyyk....',
            '.....kyyyyk.....',
            '......kyyk......',
            '....kfk..kfk....',
            '................',
            '................',
          ],
        ],
      PixelBuddyKind.scooterBuddy => const [
          [
            '........kkkk....',
            '.......kwwwwk...',
            '......kbbwwwek..',
            '......kbbbbeek..',
            '...kkk.kbbbbk...',
            '..kccckbbbbbrr..',
            '..kccckkrrrkkrs.',
            'o.kccckrrrrrrrk.',
            '.okkkkrrrrrrrrk.',
            '..krrrrrrrrrrk..',
            '..kffk....kffk..',
            '.kfwwfk..kfwwfk.',
            '.kfwffk..kfwffk.',
            '..kffk....kffk..',
            '...kk......kk...',
            '................',
          ],
          [
            '........kkkk....',
            '.......kwwwwk...',
            '......kbbwwwek..',
            '......kbbbbeek..',
            '..kkk..kbbbbk...',
            '.kccck.bbbbbrr..',
            '.kccckkkrrrkkry.',
            '..kccckrrrrrrrk.',
            'o..kkkkrrrrrrrk.',
            '.o.krrrrrrrrrk..',
            '..kffk....kffk..',
            '.kffwfk..kffwfk.',
            '.kfwffk..kfwffk.',
            '..kffk....kffk..',
            '...kk......kk...',
            '................',
          ],
          [
            '.......kkkk.....',
            '......kwwwwk....',
            '.....kbbwwwek...',
            '.....kbbbbeek...',
            '..kkk.kbbbbk....',
            '.kccckbbbbbrr...',
            '.kccckkrrrkkrs..',
            'o.kccckrrrrrrrk.',
            '.okkkkrrrrrrrrk.',
            '..krrrrrrrrrrk..',
            '..kffk....kffk..',
            '.kfwwfk..kfwwfk.',
            '.kfwwfk..kfwwfk.',
            '..kffk....kffk..',
            '...kk......kk...',
            '................',
          ],
          [
            '........kkkk....',
            '.......kwwwwk...',
            '......kbbwwwek..',
            '......kbbbbeek..',
            '...kkk.kbbbbk...',
            '..kccckbbbbbrrg.',
            'o.kccckkrrrkkrs.',
            '.okccckrrrrrrrk.',
            '..kkkkrrrrrrrrk.',
            '...krrrrrrrrrk..',
            '..kffk....kffk..',
            '.kffwfk..kffwfk.',
            '.kfwffk..kfwffk.',
            '..kffk....kffk..',
            '...kk......kk...',
            '................',
          ],
        ],
      PixelBuddyKind.searchBuddy => const [
          [
            '......knn.......',
            '.......kn....s..',
            '.....kkkkkk.....',
            '...kkllllllkk...',
            '..kllvvvvvvllk..',
            '.kllvvvvvvvvllk.',
            '.kvkeekvvkeekvk.',
            '.kvkeekvvkeekvk.',
            '.kvppvvmmvvppvk.',
            '.kvvvvvvvvvvvvk.',
            '..kuuuuuuuuuuk..',
            '...kkvv..vvkk...',
            '....kff..ffk....',
            '.....kk..kk.....',
            '................',
            '................',
          ],
          [
            '.......nnk......',
            '.s.....nk....g..',
            '.....kkkkkk.....',
            '...kkllllllkk...',
            '..kllvvvvvvllk..',
            '.kllvvvvvvvvllk.',
            '.kvkwwkvvkwwkvk.',
            '.kvkvvkvvkvvkvk.',
            '.kvppmmmmmmppvk.',
            '.kvvvvvvvvvvvvk.',
            '..kuuuuuuuuuuk..',
            '...kkvv..vvkk...',
            '...kff....ffk...',
            '....kk....kk....',
            '................',
            '................',
          ],
          [
            '......knn.......',
            '.......kn....s..',
            '.....kkkkkk.....',
            '...kkllllllkk...',
            '..kllvvvvvvllk..',
            '.kllvvvvvvvvllk.',
            '.kvkeekvvkeekvk.',
            '.kvkewkvvkewkvk.',
            '.kvppvvmmvvppvk.',
            '.kvvvvvvvvvvvvk.',
            '..kuuuuuuuuuuk..',
            '...kkvv..vvkk...',
            '....kff..ffk....',
            '.....kk..kk.....',
            '................',
            '................',
          ],
          [
            '......nkn....s..',
            '.......n........',
            '.....kkkkkk.....',
            '...kkllllllkk...',
            '..kllvvvvvvllk..',
            '.kllvvvvvvvvllk.',
            '.kvkeekvvkeekvk.',
            '.kvkewkvvkewkvk.',
            '.kvppvvmmvvppvk.',
            '..kuuuuuuuuuuk..',
            '..kuuuuuuuuuuk..',
            '...kkvv..vvkk...',
            '...kff....ffk...',
            '....kk....kk....',
            '................',
            '................',
          ],
        ],
    };
