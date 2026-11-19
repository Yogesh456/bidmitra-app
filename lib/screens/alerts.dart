import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../api.dart';
import '../custom_alerts.dart';
import '../models.dart';
import '../utils.dart';
import '../widgets.dart';

/// Custom Alerts — upyogkarta apni category set karta hai (rajya, category,
/// shabd, kam-se-kam value); usse match karne wale tender yahin dikhte hain.
class AlertPrefs {
  String state;
  String sector;
  String q;
  int minValue; // ₹ me; 0 = koi seema nahi
  AlertPrefs({this.state = '', this.sector = '', this.q = '', this.minValue = 0});

  bool get isEmpty => state.isEmpty && sector.isEmpty && q.isEmpty && minValue == 0;

  Map<String, dynamic> toJson() =>
      {'state': state, 'sector': sector, 'q': q, 'minValue': minValue};
  factory AlertPrefs.fromJson(Map<String, dynamic> j) => AlertPrefs(
        state: (j['state'] ?? '').toString(),
        sector: (j['sector'] ?? '').toString(),
        q: (j['q'] ?? '').toString(),
        minValue: (j['minValue'] as num? ?? 0).toInt(),
      );
}

class AlertsScreen extends StatefulWidget {
  final void Function(Tender) onOpenTender;
  const AlertsScreen({super.key, required this.onOpenTender});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  final _qCtrl = TextEditingController();
  AlertPrefs _prefs = AlertPrefs();
  AppMeta? _meta;
  List<Tender> _matches = [];
  int _total = 0;
  bool _loading = true;
  bool _saving = false;

  /// Custom (naam-wale) alerts ke match — alert id → (kul, pehle kuch tender)
  final Map<String, ({int total, List<Tender> top})> _alertMatches = {};
  bool _alertsLoading = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString('alert_prefs');
      if (raw != null) _prefs = AlertPrefs.fromJson(jsonDecode(raw));
      _qCtrl.text = _prefs.q;
    } catch (_) {}
    try {
      _meta = await fetchMeta();
    } catch (_) {}
    if (mounted) {
      setState(() {});
      _refreshMatches();
      _refreshAlertMatches();
    }
  }

  Future<void> _refreshAlertMatches() async {
    setState(() => _alertsLoading = true);
    for (final a in customAlerts.all) {
      try {
        final page = await fetchTenders(
          state: a.state.isEmpty ? null : a.state,
          sector: a.sector.isEmpty ? null : a.sector,
          source: a.source.isEmpty ? null : a.source,
          type: a.type.isEmpty ? null : a.type,
          q: a.q.isEmpty ? null : a.q,
          sort: 'new',
          limit: 3,
          minValue: a.minValue,
          maxValue: a.maxValue,
        );
        _alertMatches[a.id] = (total: page.total, top: page.tenders);
      } catch (_) {
        // kisi ek alert ke fail hone par baaki chalte rahenge
      }
    }
    if (mounted) setState(() => _alertsLoading = false);
  }

  Future<void> _refreshMatches() async {
    setState(() => _loading = true);
    try {
      final page = await fetchTenders(
        state: _prefs.state.isEmpty ? null : _prefs.state,
        sector: _prefs.sector.isEmpty ? null : _prefs.sector,
        q: _prefs.q.isEmpty ? null : _prefs.q,
        sort: 'new',
        limit: 40,
      );
      var list = page.tenders;
      var total = page.total;
      if (_prefs.minValue > 0) {
        list = list
            .where((t) => t.valueInr != null && t.valueInr! >= _prefs.minValue)
            .toList();
        total = list.length;
      }
      if (!mounted) return;
      setState(() {
        _matches = list;
        _total = total;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final p = await SharedPreferences.getInstance();
    await p.setString('alert_prefs', jsonEncode(_prefs.toJson()));
    if (!mounted) return;
    setState(() => _saving = false);
    _snack(_prefs.isEmpty
        ? 'Alert band kar diya gaya'
        : 'Alert set ho gaya — match karne wale tender neeche dikhenge');
    _refreshMatches();
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  @override
  void dispose() {
    _qCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: AppBar(
        backgroundColor: const Color(Brand.navy),
        foregroundColor: Colors.white,
        title: const Text('My Alerts',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(Brand.cardRadius),
                border: Border.all(color: const Color(Brand.border))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Apni category set kijiye',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(Brand.navy))),
                const SizedBox(height: 4),
                const Text(
                    'Jo cheez khaali chhodenge, woh sab par lagu hogi.',
                    style: TextStyle(fontSize: 12, color: Color(Brand.muted))),
                const SizedBox(height: 12),
                _dropdown(
                  label: 'Rajya',
                  value: _prefs.state,
                  items: [
                    '',
                    ...(_meta?.states.map((s) => s.name) ?? const <String>[])
                  ],
                  onChanged: (v) => setState(() => _prefs.state = v ?? ''),
                ),
                const SizedBox(height: 10),
                _dropdown(
                  label: 'Category',
                  value: _prefs.sector,
                  items: [
                    '',
                    ...(_meta?.sectors.map((s) => s.key) ?? const <String>[])
                  ],
                  labelOf: (k) => k.isEmpty
                      ? 'Sab Category'
                      : (_meta?.sectors
                              .where((s) => s.key == k)
                              .map((s) => s.label)
                              .firstOrNull ??
                          k),
                  onChanged: (v) => setState(() => _prefs.sector = v ?? ''),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _qCtrl,
                  decoration: _inputDeco('Shabd (jaise: road, solar, computer)'),
                  onChanged: (v) => _prefs.q = v.trim(),
                ),
                const SizedBox(height: 10),
                _dropdown(
                  label: 'Kam-se-kam Tender Value',
                  value: '${_prefs.minValue}',
                  items: const ['0', '100000', '1000000', '5000000', '10000000'],
                  labelOf: (v) => v == '0'
                      ? 'Koi seema nahi'
                      : '${fmtInr(int.parse(v))} se upar',
                  onChanged: (v) =>
                      setState(() => _prefs.minValue = int.parse(v ?? '0')),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: const Icon(PhosphorIconsRegular.bellRinging,
                        size: 18),
                    label: Text(_saving ? 'Save ho raha hai…' : 'Alert Set Kijiye',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(Brand.royal),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _customAlertsSection(),
          const SizedBox(height: 16),
          Row(children: [
            const Text('Match karne wale tender',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Color(Brand.navy))),
            const SizedBox(width: 8),
            if (!_loading)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                    color: const Color(Brand.tint),
                    borderRadius: BorderRadius.circular(999)),
                child: Text('$_total',
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(Brand.royal))),
              ),
          ]),
          const SizedBox(height: 8),
          if (_loading)
            const Padding(
                padding: EdgeInsets.all(24), child: LoadingView())
          else if (_matches.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'Abhi in sharton se koi tender match nahi kar raha. Shartein thodi dheeli karke dekhiye.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(Brand.secondary), height: 1.5),
              ),
            )
          else
            ..._matches.map((t) =>
                TenderCard(tender: t, onTap: () => widget.onOpenTender(t))),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  /// Blueprint Screen 18 — naam-wale Custom Alerts (Explore se bante hain)
  Widget _customAlertsSection() {
    final labels = <String, String>{
      for (final s in (_meta?.sectors ?? <SectorItem>[])) s.key: s.label
    };
    return AnimatedBuilder(
      animation: customAlerts,
      builder: (_, __) {
        final alerts = customAlerts.all;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Custom Alerts',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Color(Brand.navy))),
            const SizedBox(height: 4),
            const Text(
              'Explore me khoj karke "Alert Banaiye" se naam-wale alert bante hain. Yahan har alert ke naye match dikhte hain.',
              style: TextStyle(
                  fontSize: 12, height: 1.45, color: Color(Brand.muted)),
            ),
            const SizedBox(height: 10),
            if (alerts.isEmpty)
              const Text('Abhi koi custom alert nahi hai.',
                  style: TextStyle(color: Color(Brand.secondary)))
            else
              for (final a in alerts) ...[
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(Brand.cardRadius),
                      border: Border.all(color: const Color(Brand.border))),
                  child: Row(
                    children: [
                      const Icon(PhosphorIconsRegular.bellRinging,
                          size: 20, color: Color(Brand.royal)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(a.name,
                                style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Color(Brand.navy))),
                            const SizedBox(height: 2),
                            Text(a.summary(labels),
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(Brand.muted))),
                          ],
                        ),
                      ),
                      if (_alertsLoading)
                        const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Color(Brand.royal)))
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                              color: const Color(Brand.tint),
                              borderRadius: BorderRadius.circular(999)),
                          child: Text(
                              '${_alertMatches[a.id]?.total ?? 0} match',
                              style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(Brand.royal))),
                        ),
                      IconButton(
                        icon: const Icon(PhosphorIconsRegular.trash,
                            size: 18, color: Color(Brand.danger)),
                        onPressed: () async {
                          await customAlerts.remove(a.id);
                          _snack('Alert hataya gaya');
                        },
                      ),
                    ],
                  ),
                ),
                if (!_alertsLoading &&
                    (_alertMatches[a.id]?.top.isNotEmpty ?? false))
                  ...(_alertMatches[a.id]!.top.map((t) => TenderCard(
                      tender: t, onTap: () => widget.onOpenTender(t)))),
                const SizedBox(height: 10),
              ],
          ],
        );
      },
    );
  }

  InputDecoration _inputDeco(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 13, color: Color(Brand.muted)),
        filled: true,
        fillColor: const Color(0xFFF7F8FB),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(Brand.border))),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(Brand.border))),
      );

  Widget _dropdown({
    required String label,
    required String value,
    required List<String> items,
    required void Function(String?) onChanged,
    String Function(String)? labelOf,
  }) {
    final safeValue = items.contains(value) ? value : '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(Brand.muted))),
        const SizedBox(height: 5),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
              color: const Color(0xFFF7F8FB),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(Brand.border))),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: safeValue,
              isExpanded: true,
              style: const TextStyle(fontSize: 13, color: Color(Brand.navy)),
              items: items
                  .map((it) => DropdownMenuItem(
                      value: it,
                      child: Text(labelOf != null
                          ? labelOf(it)
                          : (it.isEmpty ? 'Sab Rajya' : it))))
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}
