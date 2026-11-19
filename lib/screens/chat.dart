import 'dart:async';
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../api.dart';
import '../utils.dart';
import '../widgets.dart';

/// Expert Chat — app ke andar hi BidMitra expert team se baat.
/// Wahi "Get Guidance from Expert" pravesh hai: tender samajhna,
/// eligibility, documentation aur filing — sab par salaah.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  List<ChatMsg> _msgs = [];
  bool _loading = true;
  bool _sending = false;
  final _input = TextEditingController();
  final _scroll = ScrollController();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    // Screen khuli rahe to har 15 second me naye jawab apne aap aa jayein
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _load(soft: true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load({bool soft = false}) async {
    try {
      final msgs = await fetchChat();
      if (!mounted) return;
      setState(() {
        _msgs = msgs;
        _loading = false;
      });
      _toBottom();
    } catch (e) {
      if (!mounted) return;
      if (!soft) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(e is ApiException
                ? e.message
                : 'Chat load nahi ho payi. Dobara koshish kijiye.')));
      }
    }
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut);
      }
    });
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await sendChat(text);
      _input.clear();
      await _load(soft: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e is ApiException
              ? e.message
              : 'Sandesh nahi gaya. Dobara koshish kijiye.')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: AppBar(
        backgroundColor: const Color(Brand.navy),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Expert Chat',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
            Text('BidMitra expert team — jawab aam taur par kuch ghanton me',
                style: TextStyle(fontSize: 12, color: Color(0xFFB9C4DC))),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => _load(),
            icon: const Icon(PhosphorIconsRegular.arrowClockwise, size: 20),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? const LoadingView()
                : _msgs.isEmpty
                    ? _empty()
                    : ListView.builder(
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        itemCount: _msgs.length,
                        itemBuilder: (_, i) => _bubble(_msgs[i]),
                      ),
          ),
          _inputBar(),
        ],
      ),
    );
  }

  Widget _empty() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(PhosphorIconsRegular.headset,
                size: 42, color: Color(Brand.muted)),
            SizedBox(height: 12),
            Text(
              'Namaste! Tender samajhne, eligibility jaanchne, documents ya filing — kisi bhi baat par expert se poochhiye. Neeche apna sawaal likhiye.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Color(Brand.secondary), height: 1.55, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bubble(ChatMsg m) {
    final admin = m.isAdmin;
    return Align(
      alignment: admin ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        decoration: BoxDecoration(
          color: admin ? Colors.white : const Color(Brand.royal),
          border: admin ? Border.all(color: const Color(Brand.border)) : null,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(12),
            topRight: const Radius.circular(12),
            bottomLeft: Radius.circular(admin ? 2 : 12),
            bottomRight: Radius.circular(admin ? 12 : 2),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (admin)
              const Padding(
                padding: EdgeInsets.only(bottom: 3),
                child: Text('BidMitra Expert',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(Brand.royal))),
              ),
            Text(m.text,
                style: TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: admin ? const Color(Brand.navy) : Colors.white)),
            if (m.at != null) ...[
              const SizedBox(height: 3),
              Text(fmtDate(m.at),
                  style: TextStyle(
                      fontSize: 12,
                      color: admin
                          ? const Color(Brand.muted)
                          : Colors.white.withValues(alpha: 0.75))),
            ],
          ],
        ),
      ),
    );
  }

  Widget _inputBar() {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.fromLTRB(
          12, 10, 12, 10 + MediaQuery.of(context).padding.bottom),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _input,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              decoration: InputDecoration(
                hintText: 'Apna sawaal likhiye...',
                hintStyle: const TextStyle(
                    color: Color(Brand.muted), fontSize: 13),
                filled: true,
                fillColor: const Color(Brand.bg),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                border: OutlineInputBorder(
                  borderRadius:
                      BorderRadius.circular(Brand.buttonRadius),
                  borderSide: const BorderSide(color: Color(Brand.border)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius:
                      BorderRadius.circular(Brand.buttonRadius),
                  borderSide: const BorderSide(color: Color(Brand.border)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius:
                      BorderRadius.circular(Brand.buttonRadius),
                  borderSide: const BorderSide(color: Color(Brand.royal)),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            height: 46,
            child: ElevatedButton(
              onPressed: _sending ? null : _send,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(Brand.royal),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(Brand.buttonRadius)),
              ),
              child: _sending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Text('Bhejiye',
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}
