import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Custom Tender Alerts (Blueprint Screen 18) — kai naam-wale alert,
/// har ek ki apni shartein (shabd, category, rajya, srot, rakam ki seema).
/// Phone par hi rehte hain; app khulne par match jaanche jate hain.
class CustomAlert {
  final String id;
  final String name;
  final String q;
  final String sector;
  final String state;
  final String source;
  final String type;
  final int minValue;
  final int maxValue;

  CustomAlert({
    required this.id,
    required this.name,
    this.q = '',
    this.sector = '',
    this.state = '',
    this.source = '',
    this.type = '',
    this.minValue = 0,
    this.maxValue = 0,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'q': q,
        'sector': sector,
        'state': state,
        'source': source,
        'type': type,
        'minValue': minValue,
        'maxValue': maxValue,
      };

  factory CustomAlert.fromJson(Map<String, dynamic> j) => CustomAlert(
        id: (j['id'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        q: (j['q'] ?? '').toString(),
        sector: (j['sector'] ?? '').toString(),
        state: (j['state'] ?? '').toString(),
        source: (j['source'] ?? '').toString(),
        type: (j['type'] ?? '').toString(),
        minValue: (j['minValue'] as num? ?? 0).toInt(),
        maxValue: (j['maxValue'] as num? ?? 0).toInt(),
      );

  /// Sharton ka chhota saransh — card par dikhane ke liye
  String summary(Map<String, String> sectorLabels) {
    final bits = <String>[];
    if (q.isNotEmpty) bits.add('Shabd: $q');
    if (sector.isNotEmpty) bits.add(sectorLabels[sector] ?? sector);
    if (state.isNotEmpty) bits.add(state);
    if (source.isNotEmpty) bits.add(source.toUpperCase());
    if (type.isNotEmpty) bits.add(type);
    if (minValue > 0) bits.add('₹$minValue+');
    if (maxValue > 0) bits.add('₹$maxValue tak');
    return bits.isEmpty ? 'Saare tender' : bits.join(' • ');
  }
}

class CustomAlerts extends ChangeNotifier {
  static const _key = 'custom_alerts_v1';
  static const maxAlerts = 5;
  final List<CustomAlert> _items = [];

  List<CustomAlert> get all => List.unmodifiable(_items);

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw != null) {
        final list = jsonDecode(raw) as List<dynamic>;
        _items.clear();
        for (final j in list) {
          _items.add(CustomAlert.fromJson(j as Map<String, dynamic>));
        }
      }
    } catch (_) {
      _items.clear();
    }
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _key, jsonEncode(_items.map((e) => e.toJson()).toList()));
  }

  Future<bool> add(CustomAlert a) async {
    if (_items.length >= maxAlerts) return false;
    _items.add(a);
    notifyListeners();
    await _persist();
    return true;
  }

  Future<void> remove(String id) async {
    _items.removeWhere((x) => x.id == id);
    notifyListeners();
    await _persist();
  }
}

/// Poore app me ek hi custom alerts store
final customAlerts = CustomAlerts();
