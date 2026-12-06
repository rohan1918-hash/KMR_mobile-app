import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_error.dart';
import '../../core/theme/brand.dart';
import '../../core/widgets/brand_widgets.dart';
import '../product/models/product_detail_model.dart';

const _starWords = ['', 'Terrible', 'Poor', 'Okay', 'Good', 'Excellent'];

/// Five big tappable stars with a word for the chosen rating.
class StarPicker extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;
  const StarPicker({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 1; i <= 5; i++)
            Semantics(
              button: true,
              label: '$i star${i == 1 ? '' : 's'}',
              selected: i <= value,
              child: InkResponse(
                onTap: () => onChanged(i),
                radius: 26,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: AnimatedScale(
                    scale: i <= value ? 1.08 : 1,
                    duration: const Duration(milliseconds: 140),
                    child: Icon(i <= value ? Icons.star_rounded : Icons.star_outline_rounded,
                        size: 42, color: i <= value ? const Color(0xFFF59E0B) : Brand.lavenderLine),
                  ),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 4),
        SizedBox(
          height: 20,
          child: Text(value == 0 ? 'Tap a star to rate' : _starWords[value],
              style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: value == 0 ? FontWeight.w400 : FontWeight.w600,
                  color: value == 0 ? Brand.muted : Brand.ink)),
        ),
      ]);
}

/// Small read-only stars, e.g. "★★★★☆" next to an item the customer has rated.
class StarRow extends StatelessWidget {
  final int value;
  final double size;
  const StarRow({super.key, required this.value, this.size = 15});
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 1; i <= 5; i++)
          Icon(i <= value ? Icons.star_rounded : Icons.star_outline_rounded,
              size: size, color: i <= value ? const Color(0xFFF59E0B) : Brand.lavenderLine),
      ]);
}

Widget _sheetFrame(BuildContext context, {required Widget child}) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
          child: child,
        ),
      ),
    );

InputDecoration _field(String hint) => InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Brand.faint, fontSize: 14),
      filled: true,
      fillColor: Brand.page,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Brand.line)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Brand.violet, width: 1.4)),
    );

/// Write or edit a review of a product the customer received. Returns true once saved.
Future<bool> showReviewSheet(
  BuildContext context, {
  required int productId,
  required String productName,
  String? imageUrl,
  ReviewModel? existing,
}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ReviewSheet(productId: productId, productName: productName, imageUrl: imageUrl, existing: existing),
  );
  if (saved == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(existing == null ? 'Thanks! Your review is posted.' : 'Your review is updated.')),
    );
  }
  return saved == true;
}

class _ReviewSheet extends StatefulWidget {
  final int productId;
  final String productName;
  final String? imageUrl;
  final ReviewModel? existing;
  const _ReviewSheet({required this.productId, required this.productName, this.imageUrl, this.existing});
  @override
  State<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<_ReviewSheet> {
  late int _rating = widget.existing?.rating ?? 0;
  late final _title = TextEditingController(text: widget.existing?.title ?? '');
  late final _body = TextEditingController(text: widget.existing?.body ?? '');
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ApiClient.dio.post('/api/products/${widget.productId}/reviews', data: {
        'rating': _rating,
        'title': _title.text.trim(),
        'body': _body.text.trim(),
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = apiMessage(e, "Couldn't post your review. Please try again.");
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => _sheetFrame(
        context,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text(widget.existing == null ? 'Rate this product' : 'Edit your review',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Brand.ink)),
          const SizedBox(height: 12),
          Row(children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: Brand.page, borderRadius: BorderRadius.circular(12)),
              clipBehavior: Clip.antiAlias,
              child: widget.imageUrl == null || widget.imageUrl!.isEmpty
                  ? const Icon(Icons.shopping_bag_outlined, color: Brand.lilac)
                  : CachedNetworkImage(imageUrl: widget.imageUrl!, fit: BoxFit.contain),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(widget.productName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Brand.ink)),
            ),
          ]),
          const SizedBox(height: 18),
          StarPicker(value: _rating, onChanged: (v) => setState(() => _rating = v)),
          const SizedBox(height: 16),
          TextField(
            controller: _title,
            maxLength: 120,
            textCapitalization: TextCapitalization.sentences,
            decoration: _field('Title (optional), e.g. "Great value"').copyWith(counterText: ''),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _body,
            maxLength: 2000,
            minLines: 3,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            decoration: _field('What did you like or dislike? (optional)').copyWith(counterText: ''),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: const TextStyle(color: Brand.danger, fontSize: 13)),
          ],
          const SizedBox(height: 16),
          GradientButton(
            label: widget.existing == null ? 'Post review' : 'Save changes',
            loading: _busy,
            onPressed: _rating == 0 || _busy ? null : _submit,
          ),
          const SizedBox(height: 8),
          const Text('Your name and review are shown to other customers.',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, color: Brand.muted)),
        ]),
      );
}

/// Rate the delivery partner after delivery. Returns true once saved.
Future<bool> showDeliveryRatingSheet(BuildContext context, {required int orderId, String? partnerName}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _DeliverySheet(orderId: orderId, partnerName: partnerName),
  );
  if (saved == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Thanks for rating your delivery!')));
  }
  return saved == true;
}

class _DeliverySheet extends StatefulWidget {
  final int orderId;
  final String? partnerName;
  const _DeliverySheet({required this.orderId, this.partnerName});
  @override
  State<_DeliverySheet> createState() => _DeliverySheetState();
}

class _DeliverySheetState extends State<_DeliverySheet> {
  int _rating = 0;
  final _comment = TextEditingController();
  final _tags = <String>{};
  bool _busy = false;
  String? _error;

  static const _good = ['On time', 'Polite', 'Careful with the parcel', 'Easy to reach'];
  static const _bad = ['Late', 'Rude', 'Parcel damaged', 'Hard to reach'];

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final text = [_tags.join(', '), _comment.text.trim()].where((s) => s.isNotEmpty).join('. ');
    try {
      await ApiClient.dio.post('/api/orders/${widget.orderId}/rate-delivery', data: {'rating': _rating, 'comment': text});
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = apiMessage(e, "Couldn't save your rating. Please try again.");
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final who = (widget.partnerName ?? '').trim().isEmpty ? 'your delivery partner' : widget.partnerName!.trim().split(' ').first;
    final tags = _rating == 0 ? const <String>[] : (_rating >= 4 ? _good : _bad);
    return _sheetFrame(
      context,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(color: Brand.lavenderTile, shape: BoxShape.circle),
            child: const Icon(Icons.delivery_dining_rounded, color: Brand.violet, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text('How was your delivery with $who?',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Brand.ink, height: 1.3)),
          ),
        ]),
        const SizedBox(height: 18),
        StarPicker(
          value: _rating,
          onChanged: (v) => setState(() {
            if ((v >= 4) != (_rating >= 4)) _tags.clear();
            _rating = v;
          }),
        ),
        if (tags.isNotEmpty) ...[
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in tags)
                FilterChip(
                  label: Text(t),
                  selected: _tags.contains(t),
                  showCheckmark: false,
                  labelStyle: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: _tags.contains(t) ? Brand.violetDeep : Brand.inkSoft),
                  selectedColor: Brand.lavender,
                  backgroundColor: Colors.white,
                  side: BorderSide(color: _tags.contains(t) ? Brand.lilac : Brand.line),
                  shape: const StadiumBorder(),
                  onSelected: (on) => setState(() => on ? _tags.add(t) : _tags.remove(t)),
                ),
            ],
          ),
        ],
        const SizedBox(height: 14),
        TextField(
          controller: _comment,
          maxLength: 300,
          minLines: 2,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          decoration: _field('Anything else? (optional)').copyWith(counterText: ''),
        ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(_error!, style: const TextStyle(color: Brand.danger, fontSize: 13)),
        ],
        const SizedBox(height: 16),
        GradientButton(label: 'Submit rating', loading: _busy, onPressed: _rating == 0 || _busy ? null : _submit),
      ]),
    );
  }
}
