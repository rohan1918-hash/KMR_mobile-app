import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../constants/app_colors.dart';
import '../../features/auth/providers/auth_provider.dart';

/// Returns true if a real user is signed in. For guests it shows a "sign in to
/// continue" sheet and returns false — callers should abort the action.
bool requireAuth(BuildContext context, WidgetRef ref, {String action = 'continue'}) {
  final user = ref.read(authProvider).valueOrNull;
  if (user != null) return true;

  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, size: 44, color: AppColors.dark),
            const SizedBox(height: 12),
            Text('Sign in to $action',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            const Text('Create a free account or sign in to shop and place orders.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.textGrey)),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  context.push('/login');
                },
                child: const Text('Sign in', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Keep browsing', style: TextStyle(color: AppColors.textGrey)),
            ),
          ],
        ),
      ),
    ),
  );
  return false;
}

/// True when the current user is a guest (not signed in).
bool isGuest(WidgetRef ref) => ref.read(authProvider).valueOrNull == null;
