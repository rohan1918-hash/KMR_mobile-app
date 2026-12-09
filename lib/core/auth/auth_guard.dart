import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/providers/auth_provider.dart';
import '../theme/brand.dart';
import '../widgets/brand_widgets.dart';

/// Returns true if a real user is signed in. For guests it shows a "sign in to
/// continue" sheet and returns false — callers should abort the action.
bool requireAuth(BuildContext context, WidgetRef ref, {String action = 'continue'}) {
  final user = ref.read(authProvider).valueOrNull;
  if (user != null) return true;

  showModalBottomSheet(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) {
      final c = ctx.vr;
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 6, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(color: c.accentTile, shape: BoxShape.circle, border: Border.all(color: c.accentLine)),
                child: Icon(Icons.lock_outline_rounded, size: 30, color: c.accentDeep),
              ),
              const SizedBox(height: 14),
              Text('Sign in to $action',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.ink)),
              const SizedBox(height: 6),
              Text('Create a free account or sign in to shop and place orders.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13.5, color: c.muted, height: 1.45)),
              const SizedBox(height: 20),
              GradientButton(
                label: 'Sign in',
                onPressed: () {
                  Navigator.pop(ctx);
                  context.push('/login');
                },
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('Keep browsing', style: TextStyle(color: c.muted)),
              ),
            ],
          ),
        ),
      );
    },
  );
  return false;
}

bool isGuest(WidgetRef ref) => ref.read(authProvider).valueOrNull == null;
