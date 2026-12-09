import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_responsive.dart';
import '../../../core/widgets/vr_skeletons.dart';
import '../legal_api.dart';
import '../../../core/widgets/async_view.dart';

/// Renders one policy natively from the server's structured blocks.
class LegalDocumentScreen extends ConsumerWidget {
  final String slug;
  final String? title;
  const LegalDocumentScreen({super.key, required this.slug, this.title});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.vr;
    final doc = ref.watch(legalDocProvider(slug));
    return Scaffold(
      backgroundColor: c.card,
      appBar: AppBar(title: Text(title ?? doc.valueOrNull?.title ?? 'Policy')),
      body: VrConstrained(
        maxWidth: 720,
        child: doc.view(
          loading: () => const VrListSkeleton(count: 6, itemHeight: 72),
          error: (e, _) => ErrorView(error: e, title: "Couldn't load this document", onRetry: () => ref.invalidate(legalDocProvider(slug))),
          data: (d) => SelectionArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 44),
              children: [
                Text(d.title, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 6),
                Text('Effective ${d.effectiveDate} · Version ${d.version}', style: TextStyle(fontSize: 12, color: c.muted)),
                const SizedBox(height: 14),
                for (final b in d.blocks) LegalBlockView(block: b),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LegalBlockView extends StatelessWidget {
  final LegalBlock block;
  const LegalBlockView({super.key, required this.block});

  @override
  Widget build(BuildContext context) {
    final vr = context.vr;
    final body = TextStyle(fontSize: 14.5, color: vr.inkSoft, height: 1.6);
    switch (block.type) {
      case 'h2':
        return Padding(
          padding: const EdgeInsets.only(top: 22, bottom: 6),
          child: _rich(vr, block.text ?? '', TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: vr.ink, height: 1.35)),
        );
      case 'h3':
        return Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 4),
          child: _rich(vr, block.text ?? '', TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: vr.ink)),
        );
      case 'ul':
      case 'ol':
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(children: [
            for (var i = 0; i < block.items.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(
                    width: 22,
                    child: Text(
                      block.type == 'ol' ? '${i + 1}.' : '•',
                      style: TextStyle(fontSize: 14.5, color: vr.accent, fontWeight: FontWeight.w700, height: 1.6),
                    ),
                  ),
                  Expanded(child: _rich(vr, block.items[i], body)),
                ]),
              ),
          ]),
        );
      case 'table':
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Table(
              defaultColumnWidth: const IntrinsicColumnWidth(),
              border: TableBorder(horizontalInside: BorderSide(color: vr.line)),
              children: [
                for (var r = 0; r < block.rows.length; r++)
                  TableRow(
                    decoration: BoxDecoration(color: r == 0 ? vr.accentSoft : null),
                    children: [
                      for (final cell in block.rows[r])
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 220),
                            child: _rich(vr, cell, r == 0 ? body.copyWith(fontWeight: FontWeight.w600, color: vr.ink) : body.copyWith(fontSize: 13)),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        );
      default:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: _rich(vr, block.text ?? '', body),
        );
    }
  }

  /// Supports **bold** inline.
  static Widget _rich(VrColors vr, String text, TextStyle style) {
    final spans = <TextSpan>[];
    final re = RegExp(r'\*\*(.+?)\*\*');
    var last = 0;
    for (final m in re.allMatches(text)) {
      if (m.start > last) spans.add(TextSpan(text: text.substring(last, m.start)));
      spans.add(TextSpan(text: m.group(1), style: TextStyle(fontWeight: FontWeight.w700, color: vr.ink)));
      last = m.end;
    }
    if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
    return Text.rich(TextSpan(style: style, children: spans));
  }
}
