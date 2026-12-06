import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Prices change while the app is open: a seller edits a price, an admin
/// changes the platform fee, an offer ends. Screens that stay alive all session
/// (home, the categories tab, wishlist, cart, food home) watch this counter and
/// reload quietly when it moves, keeping their content on screen meanwhile, so
/// the price on a product card is the price in the cart.
final catalogEpochProvider = StateProvider<int>((ref) => 0);

DateTime _loadedAt = DateTime.now();

/// How old prices may get before switching tabs reloads them.
const catalogMaxAge = Duration(seconds: 30);

/// Reload prices everywhere if they're older than [maxAge] (pass zero to force).
void refreshCatalog(WidgetRef ref, {Duration maxAge = catalogMaxAge}) {
  final now = DateTime.now();
  if (now.difference(_loadedAt) < maxAge) return;
  _loadedAt = now;
  ref.read(catalogEpochProvider.notifier).state++;
}

/// Tests: make the loaded prices count as old.
void debugExpireCatalog() => _loadedAt = DateTime.fromMillisecondsSinceEpoch(0);
