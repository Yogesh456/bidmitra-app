import 'package:flutter/material.dart';
import '../api.dart';
import '../models.dart';
import '../utils.dart';
import '../widgets.dart';

/// Market Jaankari — poore Bharat ke live tenderon ki ek nazar:
/// kul ginati, category/rajya/vibhaag ke hisaab se vitran, sabse bade tender.
class MarketScreen extends StatefulWidget {
  final void Function(Tender) onOpenTender;
  const MarketScreen({super.key, required this.onOpenTender});

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  Map<String, dynamic>? _data;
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
      final d = await fetchInsights();
      if (!mounted) return;
      setState(() {
        _data = d;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is ApiException
            ? e.message
            : 'Market jaankari load nahi ho payi. Dobara koshish kijiye.';
        _loading = false;
      });
    }
  }

  List<Map<String, dynamic>> _list(String key) =>
      ((_data?[key] as List?) ?? [])
          .map((e) => (e as Map).cast<String, dynamic>())
          .toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: AppBar(
        backgroundColor: const Color(Brand.navy),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Market Jaankari',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
      ),
      body: _loading
          ? const LoadingView()
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  color: const Color(Brand.royal),
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: 20),
                    children: [
                      _statCards(),
                      _sectionTitle('Category Ke Hisab Se'),
                      _sectorBars(),
                      _sectionTitle('Aagrik Rajya (Top States)'),
                      _nameCounts('topStates'),
                      _sectionTitle('Bade Vibhaag'),
                      _nameCounts('topOrgs'),
                      _sectionTitle('Sabse Bade Tender'),
                      ..._highValue(),
                    ],
                  ),
                ),
    );
  }

  Widget _statCards() {
    final total = (_data?['totalLive'] as num? ?? 0).toInt();
    final closing3 = (_data?['closing3'] as num? ?? 0).toInt();
    Widget card(int big, String label, {bool alert = false}) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(Brand.cardRadius),
              border: Border.all(color: const Color(Brand.border)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(fmtCount(big),
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: alert
                            ? const Color(Brand.danger)
                            : const Color(Brand.navy))),
                const SizedBox(height: 2),
                Text(label,
                    style: const TextStyle(
                        fontSize: 12, color: Color(Brand.muted))),
              ],
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        children: [
          card(total, 'Kul Live Tender'),
          const SizedBox(width: 12),
          card(closing3, '3 Din Me Band Hone Wale', alert: true),
        ],
      ),
    );
  }

  Widget _sectionTitle(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 8),
        child: Text(t,
            style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(Brand.navy))),
      );

  Widget _sectorBars() {
    final sectors = _list('sectors');
    if (sectors.isEmpty) return const SizedBox.shrink();
    final maxCount = sectors
        .map((s) => (s['count'] as num? ?? 0).toInt())
        .fold(0, (a, b) => a > b ? a : b);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(Brand.cardRadius),
        border: Border.all(color: const Color(Brand.border)),
      ),
      child: Column(
        children: [
          for (final s in sectors) ...[
            Row(
              children: [
                Expanded(
                  flex: 4,
                  child: Text((s['label'] ?? '').toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13, color: Color(Brand.navy))),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 5,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: maxCount == 0
                          ? 0
                          : (s['count'] as num? ?? 0).toInt() / maxCount,
                      minHeight: 7,
                      backgroundColor: const Color(Brand.bg),
                      color: const Color(Brand.royal),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 52,
                  child: Text(
                      fmtCount((s['count'] as num? ?? 0).toInt()),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(Brand.secondary))),
                ),
              ],
            ),
            if (s != sectors.last) const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  Widget _nameCounts(String key) {
    final rows = _list(key);
    if (rows.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(Brand.cardRadius),
        border: Border.all(color: const Color(Brand.border)),
      ),
      child: Column(
        children: [
          for (final r in rows) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text((r['name'] ?? '').toString(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13, color: Color(Brand.navy))),
                  ),
                  Text(fmtCount((r['count'] as num? ?? 0).toInt()),
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(Brand.navy))),
                ],
              ),
            ),
            if (r != rows.last)
              const Divider(height: 1, color: Color(Brand.border)),
          ],
        ],
      ),
    );
  }

  List<Widget> _highValue() {
    final raw = (_data?['highValue'] as List?) ?? [];
    return raw.map((e) {
      final t = Tender.fromJson((e as Map).cast<String, dynamic>());
      return TenderCard(tender: t, onTap: () => widget.onOpenTender(t));
    }).toList();
  }
}
