import 'package:flutter/material.dart';

import '../theme/brand.dart';

/// Opens a consistent Apple-minimalist modal bottom sheet with Obsidian/Saffron theming.
Future<T?> showVrModalSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  String? title,
  String? subtitle,
  bool isScrollControlled = true,
  bool showClose = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) {
      final bottom = MediaQuery.viewInsetsOf(ctx).bottom;
      return Padding(
        padding: EdgeInsets.only(bottom: bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) VrSheetHeader(title: title, subtitle: subtitle, showClose: showClose),
            Flexible(child: builder(ctx)),
          ],
        ),
      );
    },
  );
}

/// Consistent sheet header with clean title, optional subtitle and dismiss icon.
class VrSheetHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool showClose;
  final Widget? trailing;
  const VrSheetHeader({super.key, required this.title, this.subtitle, this.showClose = true, this.trailing});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 12, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.ink, letterSpacing: -0.2)),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle!, style: TextStyle(fontSize: 12.5, color: c.muted)),
              ],
            ]),
          ),
          if (trailing != null) trailing!,
          if (showClose)
            IconButton(
              tooltip: 'Close',
              onPressed: () => Navigator.pop(context),
              icon: Icon(Icons.close_rounded, color: c.muted),
            ),
        ],
      ),
    );
  }
}

/// Consistent confirmation dialog supporting destructive Saffron/Red accents.
Future<bool> showVrConfirmDialog({
  required BuildContext context,
  required String title,
  String? message,
  String cancelLabel = 'Cancel',
  required String confirmLabel,
  bool destructive = false,
}) async {
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: message == null ? null : Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(cancelLabel)),
        FilledButton(
          style: destructive ? FilledButton.styleFrom(backgroundColor: Brand.danger, foregroundColor: Colors.white) : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return res == true;
}
