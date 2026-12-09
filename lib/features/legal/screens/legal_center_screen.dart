import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_responsive.dart';
import '../../../core/widgets/vr_skeletons.dart';
import '../legal_api.dart';
import 'legal_document_screen.dart';
import '../../../core/widgets/async_view.dart';

/// All policies (Terms, Privacy, Refunds, Shipping, Grievance, ...) from the server.
class LegalCenterScreen extends ConsumerWidget {
  const LegalCenterScreen({super.key});

  static const _icons = {
    'terms-of-use': Icons.gavel_rounded,
    'privacy-policy': Icons.privacy_tip_outlined,
    'refund-policy': Icons.currency_rupee_rounded,
    'shipping-policy': Icons.local_shipping_outlined,
    'grievance-redressal': Icons.support_agent_rounded,
    'account-deletion': Icons.person_remove_outlined,
    'about-us': Icons.info_outline_rounded,
    'contact-us': Icons.call_outlined,
    'seller-terms': Icons.storefront_outlined,
    'delivery-partner-terms': Icons.two_wheeler_rounded,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.vr;
    final docs = ref.watch(legalListProvider);
    return Scaffold(
      backgroundColor: c.page,
      appBar: AppBar(title: const Text('Legal & Policies')),
      body: VrConstrained(
        maxWidth: 680,
        child: docs.view(
          loading: () => const VrListSkeleton(count: 6, itemHeight: 74),
          error: (e, _) => ErrorView(error: e, title: "Couldn't load policies", onRetry: () => ref.invalidate(legalListProvider)),
          data: (list) => ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final d = list[i];
              return AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => LegalDocumentScreen(slug: d.slug, title: d.title)),
                ),
                child: Row(children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: c.accentTile,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: c.accentLine),
                    ),
                    child: Icon(_icons[d.slug] ?? Icons.description_outlined, color: c.accent, size: 21),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(d.title, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: c.ink)),
                      if (d.summary.isNotEmpty)
                        Text(
                          d.summary,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: c.muted, height: 1.35),
                        ),
                    ]),
                  ),
                  Icon(Icons.chevron_right_rounded, color: c.faint),
                ]),
              );
            },
          ),
        ),
      ),
    );
  }
}
