import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../legal_content.dart';
import 'contact_us_screen.dart';
import 'policy_screen.dart';

/// "Legal & Policies" hub — links to every policy document plus Contact Us.
class LegalHubScreen extends StatelessWidget {
  const LegalHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: const Text('Legal & Policies')),
      body: ListView(
        children: [
          const SizedBox(height: 8),
          _Row(
            icon: Icons.description_outlined,
            label: 'Terms & Conditions',
            onTap: () => _open(context, const PolicyScreen(doc: termsDoc)),
          ),
          _Row(
            icon: Icons.privacy_tip_outlined,
            label: 'Privacy Policy',
            onTap: () => _open(context, const PolicyScreen(doc: privacyDoc)),
          ),
          _Row(
            icon: Icons.assignment_return_outlined,
            label: 'Cancellation & Refund Policy',
            onTap: () => _open(context, const PolicyScreen(doc: refundDoc)),
          ),
          _Row(
            icon: Icons.local_shipping_outlined,
            label: 'Shipping & Delivery Policy',
            onTap: () => _open(context, const PolicyScreen(doc: shippingDoc)),
          ),
          const Divider(height: 1),
          _Row(
            icon: Icons.support_agent_outlined,
            label: 'Contact Us',
            onTap: () => _open(context, const ContactUsScreen()),
          ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              '${BusinessInfo.appName} · Updated ${BusinessInfo.lastUpdated}',
              style: const TextStyle(fontSize: 12, color: AppColors.textGrey),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  void _open(BuildContext context, Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _Row({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                Icon(icon, size: 21, color: AppColors.dark),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(label,
                      style: const TextStyle(
                          fontSize: 14.5, fontWeight: FontWeight.w500, color: AppColors.textDark)),
                ),
                const Icon(Icons.chevron_right, size: 20, color: AppColors.textGrey),
              ],
            ),
          ),
        ),
        const Divider(height: 1, indent: 20),
      ],
    );
  }
}
