import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../api.dart';
import '../models.dart';
import '../utils.dart';
import '../widgets.dart';

/// Tender Calendar — band hone ki tithi ke hisaab se lage hue tender,
/// taaki koi deadline chhoote nahi.
class CalendarScreen extends StatefulWidget {
  final void Function(Tender) onOpenTender;
  const CalendarScreen({super.key, required this.onOpenTender});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  Map<String, List<Tender>> _byDay = {};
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
      final page = await fetchTenders(sort: 'closing', limit: 50);
      final map = <String, List<Tender>>{};
      for (final t in page.tenders) {
        if (t.closingAt == null) continue;
        final key = fmtDate(t.closingAt);
        map.putIfAbsent(key, () => []).add(t);
      }
      if (!mounted) return;
      setState(() {
        _byDay = map;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Calendar nahi khul paya. Dobara koshish kijiye.';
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
        title: const Text('Tender Calendar',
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
                      const Padding(
                        padding: EdgeInsets.fromLTRB(16, 14, 16, 4),
                        child: Text(
                          'Sabse pehle band hone wale tender, tithi ke hisaab se:',
                          style: TextStyle(
                              fontSize: 12.5, color: Color(0xFF64748B)),
                        ),
                      ),
                      for (final entry in _byDay.entries) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                          child: Row(children: [
                            const Icon(PhosphorIconsRegular.calendarBlank,
                                size: 18, color: Color(Brand.royal)),
                            const SizedBox(width: 7),
                            Text(entry.key,
                                style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: Color(Brand.navy))),
                            const SizedBox(width: 8),
                            Text('${entry.value.length} tender',
                                style: const TextStyle(
                                    fontSize: 12, color: Color(0xFF64748B))),
                          ]),
                        ),
                        ...entry.value.map((t) => TenderCard(
                            tender: t, onTap: () => widget.onOpenTender(t))),
                      ],
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
    );
  }
}
