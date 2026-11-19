import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../api.dart';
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

/// Blueprint Screen 19 — Vault ki shreniyan (folder samuh)
const vaultGroups = [
  'Business Registrations',
  'Financial Documents',
  'Certificates & Licences',
  'Work Experience',
  'Declaration Templates',
  'Other',
];

String vaultGroupOfDoc(String name) {
  final n = name.toLowerCase();
  if (n.contains('gst') ||
      n.contains('pan') ||
      n.contains('udyam') ||
      n.contains('registration') ||
      n.contains('shop act') ||
      n.contains('gumasta')) {
    return 'Business Registrations';
  }
  if (n.contains('itr') ||
      n.contains('balance sheet') ||
      n.contains('cheque') ||
      n.contains('bank') ||
      n.contains('ca certificate') ||
      n.contains('turnover')) {
    return 'Financial Documents';
  }
  if (n.contains('work order') ||
      n.contains('experience') ||
      n.contains('completion')) {
    return 'Work Experience';
  }
  if (n.contains('dsc') ||
      n.contains('digital signature') ||
      n.contains('licence') ||
      n.contains('license') ||
      n.contains('certificate')) {
    return 'Certificates & Licences';
  }
  if (n.contains('declaration') ||
      n.contains('affidavit') ||
      n.contains('undertaking')) {
    return 'Declaration Templates';
  }
  return 'Other';
}

class VaultScreen extends StatefulWidget {
  const VaultScreen({super.key});

  @override
  State<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends State<VaultScreen> {
  List<VaultDoc> _docs = [];
  bool _loading = true;
  List<VaultFile> _files = [];
  bool _filesLoading = true;
  bool _uploading = false;

  /// Server file ke naam → uski shreni (phone par rakhi jaati hai)
  Map<String, String> _fileGroups = {};

  @override
  void initState() {
    super.initState();
    _load();
    _loadFiles();
    _loadFileGroups();
  }

  Future<void> _loadFileGroups() async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString('vault_file_groups_v1');
      if (raw != null && mounted) {
        setState(() {
          _fileGroups = (jsonDecode(raw) as Map)
              .map((k, v) => MapEntry(k.toString(), v.toString()));
        });
      }
    } catch (_) {}
  }

  Future<void> _saveFileGroups() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('vault_file_groups_v1', jsonEncode(_fileGroups));
  }

  // ---------- Server files (Meri Files) ----------
  Future<void> _loadFiles() async {
    try {
      final files = await fetchVaultFiles();
      if (mounted) {
        setState(() {
          _files = files;
          _filesLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _filesLoading = false);
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _upload() async {
    final result = await FilePicker.platform.pickFiles(withData: true);
    if (result == null || result.files.isEmpty) return;
    final f = result.files.first;
    final bytes = f.bytes;
    if (bytes == null) {
      _snack('File padhi nahi ja payi. Dobara koshish kijiye.');
      return;
    }
    if (bytes.length > 8 * 1024 * 1024) {
      _snack('File 8 MB se badi hai — chhoti file chunein.');
      return;
    }
    if (!mounted) return;
    // File kis shreni me rakhein — Blueprint Screen 19 ke folder samuh
    final group = await showDialog<String>(
      context: context,
      builder: (_) => SimpleDialog(
        title: const Text('File Kis Shreni Me Rakhein?',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        children: [
          for (final g in vaultGroups)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, g),
              child: Text(g, style: const TextStyle(fontSize: 13)),
            ),
        ],
      ),
    );
    if (group == null) return;
    setState(() => _uploading = true);
    try {
      await uploadVaultFile(f.name, bytes);
      _fileGroups[f.name] = group;
      await _saveFileGroups();
      _snack('File upload ho gayi.');
      await _loadFiles();
    } catch (e) {
      _snack(e is ApiException
          ? e.message
          : 'Upload nahi ho paya. Dobara koshish kijiye.');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _openFile(VaultFile f) async {
    try {
      final url = await vaultDownloadLink(f.id);
      final uri = Uri.tryParse(url);
      if (uri == null ||
          !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        _snack('Download link khul nahi paya.');
      }
    } catch (e) {
      _snack(e is ApiException ? e.message : 'Link nahi ban paya.');
    }
  }

  Future<void> _deleteFile(VaultFile f) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('File hatayein?',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        content: Text('"${f.name}" hamesha ke liye hat jayegi.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Radd Kijiye')),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Hatayein')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await deleteVaultFile(f.id);
      _snack('File hata di gayi.');
      await _loadFiles();
    } catch (e) {
      _snack(e is ApiException ? e.message : 'File hati nahi.');
    }
  }

  Widget _groupHeading(String name, int count) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 6),
      child: Text('$name ($count)',
          style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(Brand.navy))),
    );
  }

  String _fileGroup(VaultFile f) =>
      _fileGroups[f.name] ?? vaultGroupOfDoc(f.name);

  List<Widget> _filesGrouped() {
    final out = <Widget>[];
    for (final g in vaultGroups) {
      final inGroup = _files.where((f) => _fileGroup(f) == g).toList();
      if (inGroup.isEmpty) continue;
      out.add(_groupHeading(g, inGroup.length));
      for (final f in inGroup) {
        out.add(Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(Brand.cardRadius),
              border: Border.all(color: const Color(Brand.border))),
          child: ListTile(
            onTap: () => _openFile(f),
            leading: const Icon(PhosphorIconsRegular.fileText,
                size: 22, color: Color(Brand.royal)),
            title: Text(f.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(Brand.navy))),
            subtitle: Text('${_fmtSize(f.size)} • ${fmtDate(f.at)}',
                style:
                    const TextStyle(fontSize: 12, color: Color(Brand.muted))),
            trailing: IconButton(
              icon: const Icon(PhosphorIconsRegular.trash,
                  size: 19, color: Color(Brand.danger)),
              onPressed: () => _deleteFile(f),
            ),
          ),
        ));
      }
    }
    return out;
  }

  List<Widget> _docsGrouped() {
    final out = <Widget>[];
    for (final g in vaultGroups) {
      final inGroup = _docs.where((d) => vaultGroupOfDoc(d.name) == g).toList();
      if (inGroup.isEmpty) continue;
      out.add(_groupHeading(g, inGroup.length));
      for (final d in inGroup) {
        out.add(Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(Brand.cardRadius),
              border: Border.all(color: const Color(Brand.border))),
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
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: const Color(Brand.navy),
                    decoration:
                        d.have ? null : TextDecoration.lineThrough,
                    decorationColor: const Color(Brand.muted))),
            subtitle: d.expiry != null
                ? Text('Validity: ${fmtDate(d.expiry)}',
                    style: TextStyle(
                        fontSize: 12,
                        color: (d.expiry!.isBefore(DateTime.now()))
                            ? const Color(Brand.danger)
                            : const Color(Brand.muted)))
                : const Text('Validity set nahi hai',
                    style:
                        TextStyle(fontSize: 12, color: Color(Brand.muted))),
            trailing: IconButton(
              icon: const Icon(PhosphorIconsRegular.calendarPlus,
                  size: 20, color: Color(Brand.royal)),
              onPressed: () => _pickExpiry(d),
            ),
          ),
        ));
      }
    }
    return out;
  }

  String _fmtSize(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    if (bytes >= 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '$bytes B';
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
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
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
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('Meri Files',
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Color(Brand.navy))),
                    ),
                    ElevatedButton.icon(
                      onPressed: _uploading ? null : _upload,
                      icon: _uploading
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Icon(PhosphorIconsRegular.uploadSimple,
                              size: 16),
                      label: const Text('Upload',
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(Brand.royal),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 9),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                                Brand.buttonRadius)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Asal document yahan surakshit rakhein (8 MB tak ki file). Bid ke samay yahin se download karke portal par lagayein.',
                  style: TextStyle(
                      fontSize: 12, height: 1.45, color: Color(Brand.muted)),
                ),
                const SizedBox(height: 10),
                if (_filesLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Center(
                        child: CircularProgressIndicator(
                            color: Color(Brand.royal))),
                  )
                else if (_files.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius:
                            BorderRadius.circular(Brand.cardRadius),
                        border:
                            Border.all(color: const Color(Brand.border))),
                    child: const Text(
                      'Abhi koi file nahi hai. GST, PAN, DSC jaise kagaz upload karke rakhein — har jagah se uplabdh rahenge.',
                      style: TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: Color(Brand.secondary)),
                    ),
                  )
                else
                  ..._filesGrouped(),
                const SizedBox(height: 18),
                const Text('Document Checklist',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(Brand.navy))),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: const Color(Brand.navy),
                      borderRadius: BorderRadius.circular(Brand.cardRadius)),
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
                const SizedBox(height: 8),
                const Text(
                  'Jo document aapke paas hai, us par sahi ka nishan lagayein. DSC jaise document ki validity ki tithi bhi note kar sakte hain.',
                  style: TextStyle(fontSize: 12, color: Color(Brand.muted)),
                ),
                const SizedBox(height: 10),
                ..._docsGrouped(),
                const SizedBox(height: 8),
                const Text(
                  'Note: Ye sirf checklist hai — asal document apne paas surakshit rakhein. Bid ke samay portal par upload aapko khud karna hota hai.',
                  style: TextStyle(fontSize: 12, color: Color(Brand.muted)),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
              ],
            ),
    );
  }
}
