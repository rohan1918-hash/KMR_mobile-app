import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../legal_content.dart';

/// Renders any policy document (Terms, Privacy, Refund, Shipping).
class PolicyScreen extends StatelessWidget {
  final PolicyDoc doc;
  const PolicyScreen({super.key, required this.doc});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: Text(doc.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        children: [
          Text(doc.title,
              style: const TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textDark)),
          const SizedBox(height: 4),
          Text(doc.subtitle,
              style: const TextStyle(fontSize: 12.5, color: AppColors.textGrey)),
          const SizedBox(height: 20),
          for (final s in doc.sections) ...[
            Text(s.heading,
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textDark)),
            const SizedBox(height: 6),
            Text(s.body,
                style: const TextStyle(
                    fontSize: 14, height: 1.55, color: AppColors.textGrey)),
            const SizedBox(height: 20),
          ],
          const Divider(),
          const SizedBox(height: 12),
          Text(
            '${BusinessInfo.legalName}\n${BusinessInfo.addressLine1}\n${BusinessInfo.addressLine2}\n'
            '${BusinessInfo.supportEmail} · ${BusinessInfo.supportPhone}',
            style: const TextStyle(fontSize: 12.5, height: 1.6, color: AppColors.textGrey),
          ),
        ],
      ),
    );
  }
}
