import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../api.dart';
import '../models.dart';
import '../push.dart';
import '../session.dart';
import '../utils.dart';
import '../widgets.dart';

/// Notifications — server se aane wali asli suchnaein: aapke sector ke naye
/// tender, request ke update, expert ke jawab aur plan ki jaankari.
/// Push (FCM) se phone par bhi yahi suchnaein aati hain.
class NotificationsScreen extends StatefulWidget {
  final void Function(Tender) onOpenTender;
  final bool adminOnly;
  const NotificationsScreen(
      {super.key, required this.onOpenTender, this.adminOnly = false});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<AppNotification> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!session.isLoggedIn) {
      setState(() {
        _loading = false;
        _items = [];
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await fetchNotifications();
      if (!mounted) return;
      setState(() {
        _items = r.items
            .where((n) =>
                widget.adminOnly ? n.type == 'admin' : n.type != 'admin')
            .toList();
        _loading = false;
      });
      if (!widget.adminOnly) Push.unread.value = 0;
      // Screen khul gaya = sab padha hua (rang is baar ke snapshot me rahega)
      markNotificationsRead().catchError((_) {});
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error =
            'Suchnaein nahi mil payin. Internet jaanch karke dobara koshish kijiye.';
        _loading = false;
      });
    }
  }

  IconData _icon(String type) {
    switch (type) {
      case 'tender':
        return PhosphorIconsRegular.bellRinging;
      case 'request':
        return PhosphorIconsRegular.clipboardText;
      case 'chat':
        return PhosphorIconsRegular.chatCircleText;
      default:
        return PhosphorIconsRegular.star;
    }
  }

  String _time(DateTime? d) {
    if (d == null) return '';
    final l = d.toLocal();
    String t;
    try {
      t = DateFormat('hh:mm a', 'en_IN').format(l);
    } catch (_) {
      t = '${l.hour}:${l.minute.toString().padLeft(2, '0')}';
    }
    return '${fmtDate(l)} · $t';
  }

  Future<void> _open(AppNotification n) async {
    if (n.tenderId == null) return;
    try {
      final t = await fetchTender(n.tenderId!);
      if (!mounted) return;
      widget.onOpenTender(t);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Ye tender ab LIVE nahi hai (band ho gaya hoga).')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: AppBar(
        backgroundColor: const Color(Brand.navy),
        foregroundColor: Colors.white,
        title: Text(widget.adminOnly ? 'Admin Suchnayein' : 'Notifications',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
        elevation: 0,
      ),
      body: _loading
          ? const LoadingView()
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : !session.isLoggedIn
                  ? _emptyView(
                      'Suchnaein dekhne ke liye pehle Login kijiye — aapke sector ke naye tender, request update aur expert jawab yahi milenge.')
                  : _items.isEmpty
                      ? _emptyView(widget.adminOnly
                          ? 'Abhi koi admin suchna nahi hai. E-Paper ke naye tender aur manual-check reminder yahan aayenge.'
                          : 'Abhi koi suchna nahi hai. Profile me apni categories chuniye — unke naye tender aate hi yahan aur phone par suchna milegi.')
                      : RefreshIndicator(
                          onRefresh: _load,
                          color: const Color(Brand.royal),
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                            itemCount: _items.length + 1,
                            itemBuilder: (_, i) {
                              if (i == _items.length) {
                                return const Padding(
                                  padding: EdgeInsets.only(top: 10),
                                  child: Text(
                                    'Push suchnaein chalu hain — naye tender aate hi phone par bhi turant milegi.',
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: Color(Brand.muted)),
                                    textAlign: TextAlign.center,
                                  ),
                                );
                              }
                              return _tile(_items[i]);
                            },
                          ),
                        ),
    );
  }

  Widget _emptyView(String msg) {
    return ListView(
      children: [
        const SizedBox(height: 70),
        const Icon(PhosphorIconsRegular.bell,
            size: 52, color: Color(Brand.muted)),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 34),
          child: Text(msg,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 13.5, height: 1.55, color: Color(Brand.secondary))),
        ),
      ],
    );
  }

  Widget _tile(AppNotification n) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(Brand.cardRadius),
        border: Border.all(color: const Color(Brand.border)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(Brand.cardRadius),
          onTap: n.tenderId != null ? () => _open(n) : null,
          child: Container(
            padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
            decoration: n.read
                ? null
                : const BoxDecoration(
                    border: Border(
                        left: BorderSide(color: Color(Brand.teal), width: 3))),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                      color: Color(Brand.tint), shape: BoxShape.circle),
                  child: Icon(_icon(n.type),
                      size: 19, color: const Color(Brand.royal)),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(n.title,
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight:
                                  n.read ? FontWeight.w600 : FontWeight.w800,
                              color: const Color(Brand.navy))),
                      if (n.body.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(n.body,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12.5,
                                height: 1.45,
                                color: Color(Brand.secondary))),
                      ],
                      const SizedBox(height: 5),
                      Text(_time(n.at),
                          style: const TextStyle(
                              fontSize: 11.5, color: Color(Brand.muted))),
                    ],
                  ),
                ),
                if (n.tenderId != null)
                  const Icon(PhosphorIconsRegular.caretRight,
                      size: 17, color: Color(Brand.muted)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
