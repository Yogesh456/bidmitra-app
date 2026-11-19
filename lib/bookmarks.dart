import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

/// Save kiye hue tender — phone par hi rehte hain (koi server nahi).
class Bookmarks extends ChangeNotifier {
  static const _key = 'saved_tenders_v1';
  final Map<String, Tender> _items = {};
  bool _loaded = false;

  bool get loaded => _loaded;
  List<Tender> get all => _items.values.toList();
  bool contains(String id) => _items.containsKey(id);

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw != null) {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        _items.clear();
        map.forEach((id, j) {
          _items[id] = Tender.fromJson(j as Map<String, dynamic>);
        });
      }
    } catch (_) {
      // kharab data par khaali shuruaat
      _items.clear();
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> toggle(Tender t) async {
    if (_items.containsKey(t.id)) {
      _items.remove(t.id);
    } else {
      _items[t.id] = t;
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _key, jsonEncode(_items.map((k, v) => MapEntry(k, v.toJson()))));
  }
}

/// Poore app me ek hi bookmarks store
final bookmarks = Bookmarks();
