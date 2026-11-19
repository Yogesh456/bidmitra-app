import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils.dart';

/// Document Vault — bid ke zaroori kagazon ki checklist: kya hai, kya nahi,
/// aur kiski validity kab khatm hoti hai (khaas taur par DSC).
/// Note: kagaz phone par file ke roop me nahi, sirf unki sthiti note hoti hai.
class VaultDoc {
  String name;
  bool have;
  DateTime? expiry;
  VaultDoc(this.name, {this.have = false, this.expiry});

  Map<String, dynamic> toJson() => {
        'name': name,
        'have': have,
        'expiry': expiry?.toIso8601String(),
      };
  factory VaultDoc.fromJson(Map<String, dynamic> j) => VaultDoc(
        (j['name'] ?? '').toString(),
        have: j['have'] == true,
        expiry: j['expiry'] == null
            ? null
            : DateTime.tryParse(j['expiry'].toString()),
      );
}

const _defaultDocs = [
  'GST Certificate',
  'PAN Card (Firm/Owner)',
  'Udyam Registration',
  'Digital Signature (DSC)',
  'Cancelled Cheque / Bank Details',
  'ITR (Pichhle 3 Saal)',
  'Balance Sheet / CA Certificate',
  'Work Order / Experience Certificate',
  'Aadhaar Card (Owner)',
  'Shop Act / Gumasta Licence',
];

class VaultScreen extends StatefulWidget {
  const VaultScreen({super.key});

  @override
  State<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends State<VaultScreen> {
  List<VaultDoc> _docs = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getStringList('vault_docs_v1');
      if (raw != null && raw.isNotEmpty) {
        _docs = raw.map((s) => VaultDoc.fromJson(jsonDecode(s))).toList();
      } else {
        _docs = _defaultDocs.map((n) => VaultDoc(n)).toList();
      }
    } catch (_) {
      _docs = _defaultDocs.map((n) => VaultDoc(n)).toList();
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList(
        'vault_docs_v1', _docs.map((d) => jsonEncode(d.toJson())).toList());
  }

  Future<void> _addDoc() async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Naya Document',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Document ka naam'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Radd Kijiye')),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, ctrl.text.trim()),
              child: const Text('Jodiye')),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      setState(() => _docs.add(VaultDoc(name, have: true)));
      _save();
    }
  }

  Future<void> _pickExpiry(VaultDoc d) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: d.expiry ?? now.add(const Duration(days: 365)),
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 3650)),
      helpText: 'Validity kab tak hai?',
    );
    if (picked != null) {
      setState(() => d.expiry = picked);
      _save();
    }
  }

  @override
  Widget build(BuildContext context) {
    final haveCount = _docs.where((d) => d.have).length;
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: AppBar(
        backgroundColor: const Color(Brand.navy),
        foregroundColor: Colors.white,
        title: const Text('Document Vault',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
        elevation: 0,
        actions: [
          IconButton(
              onPressed: _addDoc,
              icon: const Icon(PhosphorIconsRegular.plus, size: 21)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(14),
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: const Color(Brand.navy),
                      borderRadius: BorderRadius.circular(12)),
                  child: Row(children: [
                    const Icon(PhosphorIconsFill.folderOpen,
                        color: Colors.white, size: 26),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '$haveCount / ${_docs.length} document taiyaar hain',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Jo document aapke paas hai, us par sahi ka nishan lagayein. DSC jaise document ki validity ki tithi bhi note kar sakte hain.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 10),
                ..._docs.map((d) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border:
                              Border.all(color: const Color(0xFFE3E6EF))),
                      child: ListTile(
                        leading: Checkbox(
                          value: d.have,
                          activeColor: const Color(Brand.teal),
                          onChanged: (v) {
                            setState(() => d.have = v ?? false);
                            _save();
                          },
                        ),
                        title: Text(d.name,
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: const Color(Brand.navy),
                                decoration: d.have
                                    ? null
                                    : TextDecoration.lineThrough,
                                decorationColor: const Color(0xFF94A3B8))),
                        subtitle: d.expiry != null
                            ? Text('Validity: ${fmtDate(d.expiry)}',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: (d.expiry!.isBefore(DateTime.now()))
                                        ? const Color(0xFFDC2626)
                                        : const Color(0xFF64748B)))
                            : const Text('Validity set nahi hai',
                                style: TextStyle(
                                    fontSize: 12, color: Color(0xFF94A3B8))),
                        trailing: IconButton(
                          icon: const Icon(PhosphorIconsRegular.calendarPlus,
                              size: 20, color: Color(Brand.royal)),
                          onPressed: () => _pickExpiry(d),
                        ),
                      ),
                    )),
                const SizedBox(height: 8),
                const Text(
                  'Note: Ye sirf checklist hai — asal document apne paas surakshit rakhein. Bid ke samay portal par upload aapko khud karna hota hai.',
                  style: TextStyle(fontSize: 11.5, color: Color(0xFF8A90A6)),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
              ],
            ),
    );
  }
}
