import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../api.dart';
import '../models.dart';
import '../utils.dart';
import '../bookmarks.dart';

class TenderDetailsScreen extends StatefulWidget {
  final Tender tender;
  const TenderDetailsScreen({super.key, required this.tender});

  @override
  State<TenderDetailsScreen> createState() => _TenderDetailsScreenState();
}

class _TenderDetailsScreenState extends State<TenderDetailsScreen> {
  late Tender _t;
  bool _refreshing = true;

  @override
  void initState() {
    super.initState();
    _t = widget.tender;
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final fresh = await fetchTender(widget.tender.id);
      if (mounted) setState(() => _t = fresh);
    } catch (_) {
      // purana data hi kaafi hai
    }
    if (mounted) setState(() => _refreshing = false);
  }

  Future<void> _openPortal() async {
    final url = _t.portalUrl;
    if (url == null || url.isEmpty) {
      _snack('Is tender ka portal link nahi mila.');
      return;
    }
    final uri = Uri.tryParse(url);
    if (uri == null || !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      _snack('Link khul nahi paya — $url');
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final t = _t;
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: AppBar(
        backgroundColor: const Color(Brand.navy),
        foregroundColor: Colors.white,
        title: const Text('Tender Details',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
        actions: [
          AnimatedBuilder(
            animation: bookmarks,
            builder: (_, __) => IconButton(
              icon: Icon(bookmarks.contains(t.id)
                  ? PhosphorIconsFill.bookmarkSimple
                  : PhosphorIconsRegular.bookmarkSimple),
              onPressed: () async {
                await bookmarks.toggle(t);
                _snack(bookmarks.contains(t.id)
                    ? 'Tender save ho gaya'
                    : 'Tender saved se hataya gaya');
              },
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE3E6EF))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.title,
                    style: const TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        color: Color(Brand.navy),
                        height: 1.35)),
                const SizedBox(height: 6),
                if (t.org != null)
                  Text(t.org!,
                      style: const TextStyle(
                          fontSize: 13.5, color: Color(0xFF555A6E))),
                if (t.place.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Row(children: [
                      const Icon(PhosphorIconsRegular.mapPin,
                          size: 14, color: Color(0xFF64748B)),
                      const SizedBox(width: 4),
                      Text(t.place,
                          style: const TextStyle(
                              fontSize: 13, color: Color(0xFF555A6E))),
                    ]),
                  ),
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                      color: Color(daysColor(t.daysLeft)).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(PhosphorIconsRegular.clock,
                          size: 17, color: Color(daysColor(t.daysLeft))),
                      const SizedBox(width: 7),
                      Text(daysText(t.daysLeft),
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: Color(daysColor(t.daysLeft)))),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE3E6EF))),
            child: Column(
              children: [
                _row('Tender Value (anumaanit)', fmtInrFull(t.valueInr),
                    bold: true),
                _row('EMD', fmtInrFull(t.emdInr)),
                _row('Prakashit (Published)', fmtDate(t.publishedAt)),
                _row('Band Hone Ki Tithi (Closing)', fmtDate(t.closingAt),
                    bold: true),
                _row('Category', t.sectorLabel),
                _row('Rajya', t.state ?? '—'),
                _row('Jila', t.district ?? '—'),
                _row('Ref No.', t.refNo ?? '—'),
                _row('Portal', t.portalName, last: true),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFBFDBFE))),
            child: const Text(
              'Poori jaankari, documents aur bid jama karne ke liye sarkari portal par jaiye. BidMitra sirf tender ki jaankari deta hai — bid hamesha aadhikarik portal par hi bhari jati hai.',
              style: TextStyle(fontSize: 12.5, height: 1.5, color: Color(0xFF1E3A5F)),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _openPortal,
            icon: const Icon(PhosphorIconsRegular.arrowSquareOut, size: 19),
            label: const Text('Sarkari Portal Par Dekhiye',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(Brand.teal),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
          if (_refreshing)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Center(
                  child: Text('Taaza jaankari laayi ja rahi hai…',
                      style:
                          TextStyle(fontSize: 11.5, color: Color(0xFF8A90A6)))),
            ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false, bool last = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: Color(0xFFEDF0F6))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 138,
            child: Text(label,
                style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B))),
          ),
          Expanded(
            child: Text(value,
                style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                    color: const Color(Brand.navy))),
          ),
        ],
      ),
    );
  }
}
