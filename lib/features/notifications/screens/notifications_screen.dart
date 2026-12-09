import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_responsive.dart';
import '../../../core/widgets/vr_skeletons.dart';
import '../../orders/screens/order_detail_screen.dart';
import '../../auth/providers/auth_provider.dart';
import '../../../core/widgets/async_view.dart';

class AppNotification {
  final int id;
  final String title;
  final String body;
  final String type;
  final int? refId;
  final bool read;
  final DateTime? createdAt;
  const AppNotification(this.id, this.title, this.body, this.type, this.refId, this.read, this.createdAt);

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        (j['id'] as num).toInt(),
        (j['title'] ?? '').toString(),
        (j['body'] ?? '').toString(),
        (j['type'] ?? 'GENERAL').toString(),
        (j['refId'] as num?)?.toInt(),
        j['read'] == true,
        DateTime.tryParse((j['createdAt'] ?? '').toString()),
      );
}

final notificationsProvider = FutureProvider.autoDispose<List<AppNotification>>((ref) async {
  if (await ref.watch(authProvider.future) == null) return [];
  final res = await ApiClient.dio.get('/api/notifications');
  return ((res.data as Map)['rows'] as List)
      .map((e) => AppNotification.fromJson(e as Map<String, dynamic>))
      .toList();
});

final unreadCountProvider = FutureProvider.autoDispose<int>((ref) async {
  if (await ref.watch(authProvider.future) == null) return 0;
  try {
    final res = await ApiClient.dio.get('/api/notifications/unread-count');
    return ((res.data as Map)['unread'] as num).toInt();
  } catch (_) {
    return 0;
  }
});

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.vr;
    final list = ref.watch(notificationsProvider);
    return Scaffold(
      backgroundColor: c.page,
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          TextButton(
            onPressed: () async {
              await ApiClient.dio.post('/api/notifications/read-all');
              ref.invalidate(notificationsProvider);
              ref.invalidate(unreadCountProvider);
            },
            child: const Text('Mark all read'),
          ),
        ],
      ),
      body: VrConstrained(
        maxWidth: 680,
        child: list.view(
          loading: () => const VrListSkeleton(count: 6, itemHeight: 82),
          error: (e, _) => ErrorView(error: e, title: "Couldn't load notifications", onRetry: () => ref.invalidate(notificationsProvider)),
          data: (items) => items.isEmpty
              ? const EmptyState(
                  icon: Icons.notifications_none_rounded,
                  title: 'No notifications yet',
                  message: 'Order updates and offers will show up here.',
                )
              : RefreshIndicator(
                  onRefresh: () async => ref.invalidate(notificationsProvider),
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const Divider(indent: 72),
                    itemBuilder: (_, i) => _Tile(
                      n: items[i],
                      onOpen: () async {
                        final n = items[i];
                        if (!n.read) {
                          await ApiClient.dio.post('/api/notifications/${n.id}/read');
                          ref.invalidate(notificationsProvider);
                          ref.invalidate(unreadCountProvider);
                        }
                        if (n.type == 'ORDER' && n.refId != null && context.mounted) {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: n.refId!)));
                        }
                      },
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final AppNotification n;
  final VoidCallback onOpen;
  const _Tile({required this.n, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final icon = switch (n.type) {
      'ORDER' => Icons.receipt_long_rounded,
      'OFFER' => Icons.local_offer_outlined,
      'ACCOUNT' => Icons.person_outline_rounded,
      _ => Icons.notifications_none_rounded,
    };
    return InkWell(
      onTap: onOpen,
      child: Container(
        color: n.read ? null : c.accentSoft,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: c.accentTile,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: c.accentLine),
            ),
            child: Icon(icon, color: c.accent, size: 21),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                if (!n.read)
                  Container(
                    width: 7,
                    height: 7,
                    margin: const EdgeInsets.only(right: 7),
                    decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle),
                  ),
                Expanded(
                  child: Text(
                    n.title,
                    style: TextStyle(
                      color: c.ink,
                      fontWeight: n.read ? FontWeight.w500 : FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                ),
                if (n.createdAt != null)
                  Text(_when(n.createdAt!), style: TextStyle(fontSize: 11.5, color: c.faint)),
              ]),
              const SizedBox(height: 3),
              Text(n.body, style: TextStyle(fontSize: 13, color: c.muted, height: 1.42)),
            ]),
          ),
        ]),
      ),
    );
  }

  static String _when(DateTime t) {
    final d = DateTime.now().difference(t.toLocal());
    if (d.inMinutes < 1) return 'now';
    if (d.inHours < 1) return '${d.inMinutes}m';
    if (d.inDays < 1) return '${d.inHours}h';
    if (d.inDays < 7) return '${d.inDays}d';
    return DateFormat('d MMM').format(t.toLocal());
  }
}
