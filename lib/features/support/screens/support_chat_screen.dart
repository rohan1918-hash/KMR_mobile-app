import 'dart:async';
import 'package:flutter/material.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_responsive.dart';
import '../../../core/widgets/vr_skeletons.dart';
import '../services/support_service.dart';

/// Zepto-style live support chat for a ticket. Polls the thread so the customer
/// sees admin replies without refreshing.
class SupportChatScreen extends StatefulWidget {
  final int ticketId;
  final String subject;
  const SupportChatScreen({super.key, required this.ticketId, required this.subject});

  @override
  State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  SupportThread? _thread;
  bool _loading = true;
  bool _sending = false;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _load();
    _poll = Timer.periodic(const Duration(seconds: 5), (_) => _load(silent: true));
  }

  @override
  void dispose() {
    _poll?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    try {
      final t = await SupportService.thread(widget.ticketId);
      if (!mounted) return;
      final grew = _thread == null || t.messages.length != _thread!.messages.length;
      setState(() {
        _thread = t;
        _loading = false;
      });
      if (grew) _scrollToEnd();
    } catch (_) {
      if (!silent && mounted) setState(() => _loading = false);
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    _input.clear();
    try {
      final t = await SupportService.reply(widget.ticketId, text);
      if (mounted) setState(() => _thread = t);
      _scrollToEnd();
    } catch (_) {
      if (mounted) {
        showSnack(context, 'Could not send. Try again.', error: true);
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Scaffold(
      backgroundColor: c.page,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Support', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            Text(
              widget.subject,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: c.muted),
            ),
          ],
        ),
      ),
      body: VrConstrained(
        maxWidth: 680,
        child: Column(
          children: [
            Expanded(
              child: _loading
                  ? const VrListSkeleton(count: 5, itemHeight: 62)
                  : ListView(
                      controller: _scroll,
                      padding: const EdgeInsets.all(16),
                      children: [
                        const _SystemNote('You are chatting with Valley Rush support. We usually reply within a few minutes.'),
                        for (final m in _thread?.messages ?? <SupportMessage>[]) _Bubble(m: m),
                      ],
                    ),
            ),
            _composer(c),
          ],
        ),
      ),
    );
  }

  Widget _composer(VrColors c) {
    return Container(
      padding: EdgeInsets.fromLTRB(14, 10, 14, MediaQuery.of(context).padding.bottom + 10),
      decoration: BoxDecoration(
        color: c.card,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _input,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              decoration: InputDecoration(
                hintText: 'Type your message…',
                filled: true,
                fillColor: c.surface,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: c.line),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: c.line),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: c.accent, width: 1.5),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          CircleAvatar(
            radius: 22,
            backgroundColor: c.accent,
            child: _sending
                ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: c.onAccent))
                : IconButton(
                    icon: Icon(Icons.send_rounded, color: c.onAccent, size: 19),
                    onPressed: _send,
                  ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final SupportMessage m;
  const _Bubble({required this.m});
  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final mine = m.sender == 'USER';
    final system = m.sender == 'SYSTEM';
    if (system) return _SystemNote(m.message);
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.74),
        decoration: BoxDecoration(
          color: mine ? (c.isDark ? c.accent : Brand.obsidian) : c.card,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(mine ? 16 : 4),
            bottomRight: Radius.circular(mine ? 4 : 16),
          ),
          border: mine ? null : Border.all(color: c.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!mine)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text('Support', style: TextStyle(fontSize: 11, color: c.accentDeep, fontWeight: FontWeight.w600)),
              ),
            Text(
              m.message,
              style: TextStyle(
                fontSize: 14,
                color: mine ? (c.isDark ? Brand.obsidian : Colors.white) : c.ink,
                height: 1.38,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SystemNote extends StatelessWidget {
  final String text;
  const _SystemNote(this.text);
  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.line),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 12, color: c.muted, height: 1.45),
      ),
    );
  }
}
