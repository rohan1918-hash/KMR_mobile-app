import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_modals.dart';
import '../../../core/widgets/vr_responsive.dart';
import '../../../core/widgets/vr_skeletons.dart';
import '../services/support_service.dart';
import 'support_chat_screen.dart';

/// The customer's support requests, and a form to start a new one.
class SupportCenterScreen extends StatefulWidget {
  const SupportCenterScreen({super.key});

  @override
  State<SupportCenterScreen> createState() => _SupportCenterScreenState();
}

class _SupportCenterScreenState extends State<SupportCenterScreen> {
  late Future<List<Map<String, dynamic>>> _tickets;

  @override
  void initState() {
    super.initState();
    _tickets = SupportService.myTickets();
  }

  void _reload() => setState(() => _tickets = SupportService.myTickets());

  Future<void> _newRequest() async {
    final created = await showVrModalSheet<(int, String)>(
      context: context,
      title: 'New support request',
      subtitle: 'Tell us what went wrong and our team will reply promptly.',
      builder: (_) => const _NewRequestSheet(),
    );
    if (created == null || !mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SupportChatScreen(ticketId: created.$1, subject: created.$2)),
    );
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Scaffold(
      backgroundColor: c.page,
      appBar: AppBar(title: const Text('Help & Support')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: c.accent,
        foregroundColor: c.onAccent,
        onPressed: _newRequest,
        icon: const Icon(Icons.add_comment_outlined),
        label: const Text('New request'),
      ),
      body: VrConstrained(
        maxWidth: 680,
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _tickets,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const VrListSkeleton(count: 5, itemHeight: 86);
            }
            if (snap.hasError) {
              return EmptyState(
                icon: Icons.wifi_off_rounded,
                title: "Couldn't load your requests",
                actionLabel: 'Retry',
                onAction: _reload,
              );
            }
            final list = snap.data ?? [];
            if (list.isEmpty) {
              return const EmptyState(
                icon: Icons.support_agent_rounded,
                title: 'How can we help?',
                message: 'Start a request about an order, a payment, a refund or your account. We usually reply within minutes.',
              );
            }
            return RefreshIndicator(
              onRefresh: () async => _reload(),
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final t = list[i];
                  final status = (t['status'] ?? 'OPEN').toString();
                  final (fg, bg) = switch (status) {
                    'RESOLVED' => (Brand.success, c.successBg),
                    'IN_PROGRESS' => (Brand.warning, c.warningBg),
                    _ => (Brand.info, c.infoBg),
                  };
                  final created = DateTime.tryParse((t['createdAt'] ?? '').toString());
                  return AppCard(
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SupportChatScreen(ticketId: (t['id'] as num).toInt(), subject: t['subject'].toString()),
                        ),
                      );
                      _reload();
                    },
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(t['subject'].toString(), style: TextStyle(fontWeight: FontWeight.w600, color: c.ink)),
                          const SizedBox(height: 3),
                          Text(
                            [
                              if (t['orderId'] != null) 'Order #${t['orderId']}',
                              if (created != null) DateFormat('d MMM, h:mm a').format(created.toLocal()),
                            ].join(' · '),
                            style: TextStyle(fontSize: 12, color: c.muted),
                          ),
                        ]),
                      ),
                      StatusPill(label: status.replaceAll('_', ' ').toLowerCase(), fg: fg, bg: bg),
                    ]),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class _NewRequestSheet extends StatefulWidget {
  const _NewRequestSheet();

  @override
  State<_NewRequestSheet> createState() => _NewRequestSheetState();
}

class _NewRequestSheetState extends State<_NewRequestSheet> {
  static const _topics = [
    ('Order issue', 'ISSUE'),
    ('Payment or refund', 'ISSUE'),
    ('My account', 'ISSUE'),
    ('Something else', 'ISSUE'),
  ];
  int _topic = 0;
  final _message = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_message.text.trim().length < 10) {
      setState(() => _error = 'Tell us a little more (at least 10 characters).');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final t = _topics[_topic];
      final id = await SupportService.createTicket(type: t.$2, subject: t.$1, message: _message.text.trim());
      if (mounted) Navigator.pop(context, (id, t.$1));
    } catch (_) {
      setState(() {
        _busy = false;
        _error = "Couldn't send your request. Try again.";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (var i = 0; i < _topics.length; i++)
            ChoiceChip(
              label: Text(_topics[i].$1),
              selected: _topic == i,
              onSelected: (_) => setState(() => _topic = i),
            ),
        ]),
        const SizedBox(height: 12),
        Text(
          'Returning something? Open the order in Orders and tap Return items.',
          style: TextStyle(fontSize: 12, color: c.muted),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _message,
          maxLines: 4,
          maxLength: 1000,
          decoration: const InputDecoration(hintText: 'Describe what happened. Include the order number if it\'s about an order.'),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(_error!, style: const TextStyle(color: Brand.danger, fontSize: 13)),
          ),
        GradientButton(label: 'Send request', loading: _busy, onPressed: _submit),
      ]),
    );
  }
}
