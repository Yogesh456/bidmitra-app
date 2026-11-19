import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

/// Haal me dekhe hue tender (Blueprint Screen 04 — Recently Viewed).
/// Phone par hi rehte hain, zyada se zyada 8, sabse naya pehle.
class RecentTenders extends ChangeNotifier {
  static const _key = 'recent_tenders_v1';
  static const _max = 8;
  final List<Tender> _items = [];
  bool _loaded = false;

  bool get loaded => _loaded;
  List<Tender> get all => List.unmodifiable(_items);

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw != null) {
        final list = jsonDecode(raw) as List<dynamic>;
        _items.clear();
        for (final j in list) {
          _items.add(Tender.fromJson(j as Map<String, dynamic>));
        }
      }
    } catch (_) {
      _items.clear();
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> record(Tender t) async {
    _items.removeWhere((x) => x.id == t.id);
    _items.insert(0, t);
    while (_items.length > _max) {
      _items.removeLast();
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _key, jsonEncode(_items.map((e) => e.toJson()).toList()));
  }
}

/// Poore app me ek hi recent store
final recentTenders = RecentTenders();
