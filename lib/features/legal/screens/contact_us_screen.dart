import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_colors.dart';
import '../legal_content.dart';

/// Contact Us — required by payment gateways and app stores.
class ContactUsScreen extends StatelessWidget {
  const ContactUsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: const Text('Contact Us')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        children: [
          const Text('We’re here to help',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textDark)),
          const SizedBox(height: 6),
          const Text(
            'Reach out for anything about your orders, payments, refunds or deliveries. '
            'For order-specific issues, you can also use “Need help with this order?” inside the order details '
            'screen to chat with our support team.',
            style: TextStyle(fontSize: 14, height: 1.55, color: AppColors.textGrey),
          ),
          const SizedBox(height: 24),
          _ContactTile(
            icon: Icons.email_outlined,
            label: 'Email',
            value: BusinessInfo.supportEmail,
          ),
          _ContactTile(
            icon: Icons.phone_outlined,
            label: 'Phone',
            value: BusinessInfo.supportPhone,
          ),
          _ContactTile(
            icon: Icons.schedule_outlined,
            label: 'Support hours',
            value: BusinessInfo.supportHours,
            copyable: false,
          ),
          _ContactTile(
            icon: Icons.location_on_outlined,
            label: 'Registered address',
            value: '${BusinessInfo.addressLine1}\n${BusinessInfo.addressLine2}',
            copyable: false,
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F8FA),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Typical response time: within one business day. For urgent delivery issues, please call us '
              'during support hours.',
              style: TextStyle(fontSize: 13, height: 1.5, color: AppColors.textGrey),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool copyable;
  const _ContactTile({
    required this.icon,
    required this.label,
    required this.value,
    this.copyable = true,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: AppColors.dark),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(fontSize: 12, color: AppColors.textGrey)),
                const SizedBox(height: 3),
                Text(value,
                    style: const TextStyle(
                        fontSize: 14.5, height: 1.4, fontWeight: FontWeight.w600,
                        color: AppColors.textDark)),
              ],
            ),
          ),
          if (copyable)
            IconButton(
              icon: const Icon(Icons.copy_outlined, size: 18, color: AppColors.textGrey),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: value));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$label copied'), duration: const Duration(seconds: 1)),
                );
              },
            ),
        ],
      ),
    );
  }
}
