import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../api.dart';
import '../models.dart';
import '../utils.dart';
import '../widgets.dart';

/// Notifications — server se taaza jaankari: sabse naye tender aur
/// jo jald band hone wale hain. (Push notification Firebase ke saath aayega.)
class NotificationsScreen extends StatefulWidget {
  final void Function(Tender) onOpenTender;
  const NotificationsScreen({super.key, required this.onOpenTender});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<Tender> _fresh = [];
  List<Tender> _closing = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await Future.wait([
        fetchTenders(sort: 'new', limit: 12),
        fetchTenders(sort: 'closing', limit: 30),
      ]);
      if (!mounted) return;
      setState(() {
        _fresh = r[0].tenders;
        _closing = r[1]
            .tenders
            .where((t) => t.daysLeft != null && t.daysLeft! <= 3)
            .take(10)
            .toList();
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Jaankari nahi mil payi. Internet jaanch karke dobara koshish kijiye.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: AppBar(
        backgroundColor: const Color(Brand.navy),
        foregroundColor: Colors.white,
        title: const Text('Notifications',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
        elevation: 0,
      ),
      body: _loading
          ? const LoadingView()
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  color: const Color(Brand.royal),
                  child: ListView(
                    children: [
                      _sectionTitle(
                          PhosphorIconsRegular.bellRinging, 'Sabse Naye Tender'),
                      ..._fresh.map((t) => TenderCard(
                          tender: t, onTap: () => widget.onOpenTender(t))),
                      if (_closing.isNotEmpty) ...[
                        _sectionTitle(PhosphorIconsRegular.clockCountdown,
                            '3 Din Me Band Hone Wale'),
                        ..._closing.map((t) => TenderCard(
                            tender: t, onTap: () => widget.onOpenTender(t))),
                      ],
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'Push notification jald aa raha hai — tab tak naye tender yahan aur Home par milte rahenge.',
                          style: TextStyle(
                              fontSize: 12, color: Color(0xFF8A90A6)),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _sectionTitle(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      child: Row(children: [
        Icon(icon, size: 19, color: const Color(Brand.royal)),
        const SizedBox(width: 8),
        Text(text,
            style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: Color(Brand.navy))),
      ]),
    );
  }
}
