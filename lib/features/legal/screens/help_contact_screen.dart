import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../legal_api.dart';
import 'legal_document_screen.dart';

/// Help & Contact: support channels, grievance officer, company details.
class HelpContactScreen extends ConsumerWidget {
  /// Opens the in-app support chat (tickets), when available.
  final VoidCallback? onOpenSupportChat;
  const HelpContactScreen({super.key, this.onOpenSupportChat});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = ref.watch(companyProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Help & Contact')),
      body: info.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => EmptyState(
          icon: Icons.wifi_off_rounded,
          title: "Couldn't load contact details",
          actionLabel: 'Retry',
          onAction: () => ref.invalidate(companyProvider),
        ),
        data: (c) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (onOpenSupportChat != null) ...[
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(gradient: Brand.hero, borderRadius: BorderRadius.circular(Brand.radiusLg)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Need help with an order?',
                      style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  const Text('Chat with our team — your order details are attached automatically.',
                      style: TextStyle(color: Color(0xFFE9D5FF), fontSize: 13, height: 1.4)),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Brand.violetDeep, minimumSize: const Size(0, 44)),
                    onPressed: onOpenSupportChat,
                    icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                    label: const Text('Chat with support'),
                  ),
                ]),
              ),
              const SizedBox(height: 16),
            ],
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(children: [
                if (c.supportPhone.isNotEmpty)
                  _ContactRow(icon: Icons.call_outlined, label: 'Call us', value: c.supportPhone,
                      onTap: () => launchUrl(Uri(scheme: 'tel', path: c.supportPhone))),
                if (c.supportWhatsapp.isNotEmpty)
                  _ContactRow(icon: Icons.chat_outlined, label: 'WhatsApp', value: c.supportWhatsapp,
                      onTap: () => launchUrl(Uri.parse('https://wa.me/${c.supportWhatsapp.replaceAll(RegExp(r'[^0-9]'), '')}'),
                          mode: LaunchMode.externalApplication)),
                if (c.supportEmail.isNotEmpty)
                  _ContactRow(icon: Icons.mail_outline_rounded, label: 'Email', value: c.supportEmail,
                      onTap: () => launchUrl(Uri(scheme: 'mailto', path: c.supportEmail))),
                if (c.supportHours.isNotEmpty)
                  _ContactRow(icon: Icons.schedule_rounded, label: 'Support hours', value: c.supportHours),
              ]),
            ),
            const SizedBox(height: 20),
            const Text('Grievance Officer', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            const Text('If your issue isn\'t resolved, escalate it here. We acknowledge within 48 hours and resolve within a month.',
                style: TextStyle(fontSize: 12.5, color: Brand.muted, height: 1.4)),
            const SizedBox(height: 10),
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text((c.grievance['name'] ?? '').toString().isEmpty ? 'Grievance Officer' : c.grievance['name'].toString(),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                Text('${c.grievance['designation'] ?? ''}, ${c.legalName}',
                    style: const TextStyle(fontSize: 12.5, color: Brand.muted)),
                const SizedBox(height: 8),
                if ((c.grievance['email'] ?? '').toString().isNotEmpty)
                  _LinkText(icon: Icons.mail_outline_rounded, text: c.grievance['email'].toString(),
                      onTap: () => launchUrl(Uri(scheme: 'mailto', path: c.grievance['email'].toString()))),
                if ((c.grievance['phone'] ?? '').toString().isNotEmpty)
                  _LinkText(icon: Icons.call_outlined, text: c.grievance['phone'].toString(),
                      onTap: () => launchUrl(Uri(scheme: 'tel', path: c.grievance['phone'].toString()))),
                const SizedBox(height: 6),
                TextButton(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 32)),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => const LegalDocumentScreen(slug: 'grievance-redressal'))),
                  child: const Text('How grievances are handled →'),
                ),
              ]),
            ),
            const SizedBox(height: 20),
            const Text('Company', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(c.legalName, style: const TextStyle(fontWeight: FontWeight.w600)),
                if (c.address.isNotEmpty) Text(c.address, style: const TextStyle(fontSize: 13, color: Brand.muted, height: 1.4)),
                const SizedBox(height: 6),
                if (c.cin.isNotEmpty) _CopyLine(label: 'CIN', value: c.cin),
                if (c.gstin.isNotEmpty) _CopyLine(label: 'GSTIN', value: c.gstin),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;
  const _ContactRow({required this.icon, required this.label, required this.value, this.onTap});

  @override
  Widget build(BuildContext context) => ListTile(
        onTap: onTap,
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: Brand.lavenderTile, borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: Brand.violet, size: 20),
        ),
        title: Text(label, style: const TextStyle(fontSize: 12.5, color: Brand.muted)),
        subtitle: Text(value, style: const TextStyle(fontSize: 14.5, color: Brand.ink, fontWeight: FontWeight.w600)),
        trailing: onTap == null ? null : const Icon(Icons.chevron_right_rounded, color: Brand.faint),
      );
}

class _LinkText extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback onTap;
  const _LinkText({required this.icon, required this.text, required this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            Icon(icon, size: 16, color: Brand.violet),
            const SizedBox(width: 8),
            Text(text, style: const TextStyle(color: Brand.violet, fontWeight: FontWeight.w500)),
          ]),
        ),
      );
}

class _CopyLine extends StatelessWidget {
  final String label;
  final String value;
  const _CopyLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () {
          Clipboard.setData(ClipboardData(text: value));
          showSnack(context, '$label copied');
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Text.rich(TextSpan(children: [
            TextSpan(text: '$label  ', style: const TextStyle(color: Brand.muted, fontSize: 12.5)),
            TextSpan(text: value, style: const TextStyle(color: Brand.ink, fontSize: 13, fontWeight: FontWeight.w500)),
          ])),
        ),
      );
}
