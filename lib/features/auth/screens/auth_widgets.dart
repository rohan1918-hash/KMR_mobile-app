import 'package:flutter/material.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';

class FieldLabel extends StatelessWidget {
  final String text;
  const FieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.vr.ink),
      );
}

InputDecoration inputDecoration({String? hintText, IconData? icon}) => InputDecoration(
      hintText: hintText,
      prefixIcon: icon == null ? null : Icon(icon, size: 20),
      errorMaxLines: 2,
    );

/// Brand gradient pill — the main action on every auth screen.
class PrimaryButton extends StatelessWidget {
  final String label;
  final bool loading;
  final VoidCallback onPressed;

  const PrimaryButton({super.key, required this.label, required this.loading, required this.onPressed});

  @override
  Widget build(BuildContext context) => GradientButton(label: label, loading: loading, onPressed: onPressed);
}

/// Obsidian & Burnished Saffron header matching iOS `AuthHeaderView`.
class AuthHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? trailing;
  const AuthHeader({super.key, required this.title, required this.subtitle, this.trailing});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 18, 20, 26),
        decoration: const BoxDecoration(
          gradient: Brand.hero,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(
                children: [
                  const VrLogo(height: 26, onDark: true),
                  const Spacer(),
                  if (trailing != null) trailing!,
                ],
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.76), fontSize: 13.5, height: 1.4),
              ),
            ]),
          ),
        ),
      );
}
