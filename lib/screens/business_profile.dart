import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../api.dart';
import '../models.dart';
import '../session.dart';
import '../utils.dart';
import 'login.dart';

/// Business Profile — firm ki jaankari. Login ke baad server par save hoti hai;
/// yahi profile eligibility match aur alerts ko personal banati hai.
const turnoverBands = [
  '₹10 Lakh se kam',
  '₹10–50 Lakh',
  '₹50 Lakh – 1 Cr',
  '₹1–5 Cr',
  '₹5 Cr se zyada',
];

class BusinessProfileScreen extends StatefulWidget {
  const BusinessProfileScreen({super.key});

  @override
  State<BusinessProfileScreen> createState() => _BusinessProfileScreenState();
}

class _BusinessProfileScreenState extends State<BusinessProfileScreen> {
  final _name = TextEditingController();
  final _firm = TextEditingController();
  final _gstin = TextEditingController();
  final _pan = TextEditingController();
  final _city = TextEditingController();
  String _state = '';
  String _turnover = '';
  final Set<String> _sectors = {};
  AppMeta? _meta;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final u = session.user;
    if (u != null) {
      _name.text = u.name;
      _firm.text = u.firmName;
      _gstin.text = u.gstin;
      _pan.text = u.pan;
      _city.text = u.city;
      _state = u.state;
      _turnover = u.turnoverBand;
      _sectors.addAll(u.sectors);
    }
    fetchMeta().then((m) {
      if (mounted) setState(() => _meta = m);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _name.dispose();
    _firm.dispose();
    _gstin.dispose();
    _pan.dispose();
    _city.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!session.isLoggedIn) return;
    setState(() => _saving = true);
    try {
      final u = await saveProfile(session.token!, {
        'name': _name.text.trim(),
        'firmName': _firm.text.trim(),
        'gstin': _gstin.text.trim(),
        'pan': _pan.text.trim(),
        'city': _city.text.trim(),
        'state': _state,
        'turnoverBand': _turnover,
        'sectors': _sectors.toList(),
      });
      await session.setUser(u);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Business profile save ho gayi.')));
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Save nahi ho paya — internet jaanchiye.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!session.isLoggedIn) {
      return Scaffold(
        backgroundColor: const Color(Brand.bg),
        appBar: AppBar(
          backgroundColor: const Color(Brand.navy),
          foregroundColor: Colors.white,
          title: const Text('Business Profile',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
          elevation: 0,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(PhosphorIconsRegular.buildings,
                    size: 42, color: Color(Brand.muted)),
                const SizedBox(height: 12),
                const Text(
                  'Business profile banane ke liye pehle login kijiye — profile aapke account ke saath surakshit rahegi.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(Brand.secondary), height: 1.5),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () async {
                    await Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const LoginScreen()));
                    if (mounted) setState(() {});
                  },
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(Brand.royal),
                      foregroundColor: Colors.white),
                  child: const Text('Login Kijiye'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: AppBar(
        backgroundColor: const Color(Brand.navy),
        foregroundColor: Colors.white,
        title: const Text('Business Profile',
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
              children: [
                _field(_name, 'Aapka Naam', PhosphorIconsRegular.user),
                _field(_firm, 'Firm / Company ka Naam',
                    PhosphorIconsRegular.buildings),
                _field(_gstin, 'GSTIN (agar hai)', PhosphorIconsRegular.fileText),
                _field(_pan, 'PAN Number', PhosphorIconsRegular.identificationCard),
                _field(_city, 'Shahar (City)', PhosphorIconsRegular.mapPin),
                const SizedBox(height: 4),
                _stateDropdown(),
                const SizedBox(height: 12),
                _turnoverChips(),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text('Aapki ruchi ke kshetra (Categories)',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Color(Brand.navy))),
          const SizedBox(height: 4),
          const Text(
              'Inhi category ke tender eligibility me "match" dikhenge.',
              style: TextStyle(fontSize: 12, color: Color(Brand.muted))),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: (_meta?.sectors ?? const <SectorItem>[])
                .map((s) => FilterChip(
                      label: Text(s.label, style: const TextStyle(fontSize: 12)),
                      selected: _sectors.contains(s.key),
                      onSelected: (v) => setState(() {
                        if (v) {
                          _sectors.add(s.key);
                        } else {
                          _sectors.remove(s.key);
                        }
                      }),
                      selectedColor: const Color(0xFFDCE6FF),
                      checkmarkColor: const Color(Brand.royal),
                    ))
                .toList(),
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: _saving ? null : _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(Brand.royal),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(_saving ? 'Save ho raha hai…' : 'Profile Save Kijiye',
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _field(TextEditingController c, String label, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(fontSize: 13),
          prefixIcon: Icon(icon, size: 19),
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
        ),
      ),
    );
  }

  Widget _stateDropdown() {
    final states = _meta?.states.map((s) => s.name).toList() ?? <String>[];
    final value = states.contains(_state) ? _state : '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Rajya (State)',
            style: TextStyle(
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
              value: value,
              isExpanded: true,
              style: const TextStyle(fontSize: 13, color: Color(Brand.navy)),
              items: [
                const DropdownMenuItem(value: '', child: Text('Chuniye…')),
                ...states.map((s) => DropdownMenuItem(value: s, child: Text(s))),
              ],
              onChanged: (v) => setState(() => _state = v ?? ''),
            ),
          ),
        ),
      ],
    );
  }

  Widget _turnoverChips() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Saalana Turnover (lagbhag)',
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(Brand.muted))),
        const SizedBox(height: 6),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: turnoverBands
              .map((b) => ChoiceChip(
                    label: Text(b, style: const TextStyle(fontSize: 12)),
                    selected: _turnover == b,
                    onSelected: (v) =>
                        setState(() => _turnover = v ? b : ''),
                    selectedColor: const Color(0xFFDCE6FF),
                  ))
              .toList(),
        ),
      ],
    );
  }
}
