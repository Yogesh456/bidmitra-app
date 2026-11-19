import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

/// Bid ki pipeline ke charan (My Bids)
const bidStages = [
  'Shortlist',
  'Documents Taiyaar',
  'Bid Jama Kar Di',
  'Technical Round',
  'Financial Round',
  'Jeet Gaye',
  'Nahi Mila',
];

/// Bid workspace ki document checklist (Blueprint Screen 14)
const bidDocChecklist = [
  'GST Certificate',
  'PAN Card',
  'Udyam Registration',
  'ITR / Financial Statements',
  'Anubhav Praman Patra',
  'Technical Proposal',
  'EMD Saboot',
  'Financial Bid / BOQ',
];

class BidEntry {
  final Tender tender;
  int stage;
  String note;

  /// Checklist: document ka naam → taiyaar hai ya nahi
  final Map<String, bool> docs;
  final DateTime addedAt;
  BidEntry({
    required this.tender,
    this.stage = 0,
    this.note = '',
    Map<String, bool>? docs,
    required this.addedAt,
  }) : docs = docs ?? {};

  int get docsDone => bidDocChecklist.where((d) => docs[d] == true).length;
  int get docsTotal => bidDocChecklist.length;
  double get docsProgress => docsTotal == 0 ? 0 : docsDone / docsTotal;

  Map<String, dynamic> toJson() => {
        'tender': tender.toJson(),
        'stage': stage,
        'note': note,
        'docs': docs,
        'addedAt': addedAt.toIso8601String(),
      };

  factory BidEntry.fromJson(Map<String, dynamic> j) => BidEntry(
        tender: Tender.fromJson(j['tender'] as Map<String, dynamic>),
        stage: (j['stage'] as num? ?? 0).toInt(),
        note: (j['note'] ?? '').toString(),
        docs: ((j['docs'] as Map?) ?? {}).map(
            (k, v) => MapEntry(k.toString(), v == true)),
        addedAt:
            DateTime.tryParse((j['addedAt'] ?? '').toString()) ?? DateTime.now(),
      );
}

/// "My Bids" — phone par hi rehta hai, bina login ke bhi chalta hai.
class MyBids extends ChangeNotifier {
  final List<BidEntry> _entries = [];
  List<BidEntry> get all => List.unmodifiable(_entries);
  int get count => _entries.length;

  bool contains(String tenderId) => _entries.any((e) => e.tender.id == tenderId);

  BidEntry? entryFor(String tenderId) {
    for (final e in _entries) {
      if (e.tender.id == tenderId) return e;
    }
    return null;
  }

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getStringList('my_bids_v1') ?? [];
      _entries
        ..clear()
        ..addAll(raw
            .map((s) => BidEntry.fromJson(jsonDecode(s)))
            .toList());
    } catch (_) {}
    notifyListeners();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList(
        'my_bids_v1', _entries.map((e) => jsonEncode(e.toJson())).toList());
  }

  Future<void> add(Tender t) async {
    if (contains(t.id)) return;
    _entries.insert(0, BidEntry(tender: t, addedAt: DateTime.now()));
    await _save();
    notifyListeners();
  }

  Future<void> remove(String tenderId) async {
    _entries.removeWhere((e) => e.tender.id == tenderId);
    await _save();
    notifyListeners();
  }

  Future<void> setStage(String tenderId, int stage) async {
    final e = entryFor(tenderId);
    if (e == null) return;
    e.stage = stage;
    await _save();
    notifyListeners();
  }

  Future<void> setNote(String tenderId, String note) async {
    final e = entryFor(tenderId);
    if (e == null) return;
    e.note = note;
    await _save();
    notifyListeners();
  }

  Future<void> setDoc(String tenderId, String doc, bool done) async {
    final e = entryFor(tenderId);
    if (e == null) return;
    e.docs[doc] = done;
    await _save();
    notifyListeners();
  }
}

final myBids = MyBids();
