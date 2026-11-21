import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../api.dart';
import '../models.dart';
import '../session.dart';
import '../utils.dart';
import '../widgets.dart';

/// Location pasand ka flow — Rajya → Jila → City → Category.
/// Sign-up/login ke baad pehli baar apne aap khulta hai (firstRun),
/// aur Profile se kabhi bhi badla ja sakta hai.
/// Chunav server par save hota hai — Home feed aur notification dono
/// isi pasand ke hisaab se chalte hain.
class LocPrefsScreen extends StatefulWidget {
  final bool firstRun;
  const LocPrefsScreen({super.key, this.firstRun = false});

  @override
  State<LocPrefsScreen> createState() => _LocPrefsScreenState();
}

class _LocPrefsScreenState extends State<LocPrefsScreen> {
  AppMeta? _meta;
  String? _error;
  bool _saving = false;
  int _step = 0;

  bool _allIndia = true;
  final Set<String> _states = {};
  bool _allDistricts = true;
  final Set<String> _districts = {};
  bool _allCities = true;
  final Set<String> _cities = {};
  final Set<String> _sectors = {};

  @override
  void initState() {
    super.initState();
    final u = session.user;
    if (u != null) {
      _sectors.addAll(u.sectors);
      final lp = u.locPrefs;
      if (lp != null) {
        _allIndia = lp.allIndia;
        _states.addAll(lp.states);
        _allDistricts = lp.allDistricts;
        _districts.addAll(lp.districts);
        _allCities = lp.allCities;
        _cities.addAll(lp.cities);
      }
    }
    _loadMeta();
  }

  Future<void> _loadMeta() async {
    setState(() => _error = null);
    try {
      final m = await fetchMeta();
      if (!mounted) return;
      setState(() => _meta = m);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Jaankari load nahi ho payi. Dobara koshish kijiye.');
    }
  }

  // City ke vikalp — chune hue rajyon ki cities (dohri hata kar)
  List<MetaItem> get _cityOptions {
    final m = _meta;
    if (m == null) return const [];
    final seen = <String>{};
    final out = <MetaItem>[];
    for (final st in _states) {
      for (final c in m.citiesByState[st] ?? const <MetaItem>[]) {
        if (seen.add(c.name.toLowerCase())) out.add(c);
      }
    }
    return out;
  }

  bool get _canNext {
    switch (_step) {
      case 0:
        return _allIndia || _states.isNotEmpty;
      case 1:
        return _allDistricts || _districts.isNotEmpty;
      case 2:
        return _allCities || _cities.isNotEmpty;
      default:
        return _sectors.isNotEmpty;
    }
  }

  void _next() {
    if (!_canNext) return;
    if (_step == 0 && _allIndia) {
      setState(() => _step = 3);
    } else if (_step < 3) {
      setState(() => _step++);
    }
  }

  void _back() {
    if (_step == 3 && _allIndia) {
      setState(() => _step = 0);
    } else if (_step > 0) {
      setState(() => _step--);
    } else {
      Navigator.pop(context, false);
    }
  }

  Future<void> _save() async {
    final token = session.token;
    if (token == null) return;
    setState(() => _saving = true);
    try {
      final prefs = LocPrefs(
        allIndia: _allIndia,
        states: _allIndia ? const [] : _states.toList(),
        allDistricts: _allIndia ? true : _allDistricts,
        districts: (_allIndia || _allDistricts) ? const [] : _districts.toList(),
        allCities: _allIndia ? true : _allCities,
        cities: (_allIndia || _allCities) ? const [] : _cities.toList(),
      );
      final user = await saveLocPrefs(token, prefs, _sectors.toList());
      await session.setUser(user);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Save nahi ho paya. Internet jaanch kar dobara koshish kijiye.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: AppBar(
        backgroundColor: const Color(Brand.navy),
        foregroundColor: Colors.white,
        title: Text(widget.firstRun ? 'Apni Pasand Chuniye' : 'Tender Kshetra',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        leading: IconButton(
          icon: const Icon(PhosphorIconsRegular.arrowLeft),
          onPressed: _back,
        ),
        actions: [
          if (widget.firstRun)
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Baad me',
                  style: TextStyle(color: Color(0xFFB9C4DC), fontSize: 13)),
            ),
        ],
      ),
      body: _meta == null
          ? (_error != null
              ? ErrorView(message: _error!, onRetry: _loadMeta)
              : const LoadingView())
          : Column(
              children: [
                _progress(),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (_step == 0) ..._stepStates(),
                      if (_step == 1) ..._stepDistricts(),
                      if (_step == 2) ..._stepCities(),
                      if (_step == 3) ..._stepSectors(),
                    ],
                  ),
                ),
                _bottomBar(),
              ],
            ),
    );
  }

  Widget _progress() {
    const labels = ['Rajya', 'Jila', 'City', 'Category'];
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0)
              Expanded(
                  child: Container(
                      height: 2,
                      color: Color(i <= _step ? Brand.royal : Brand.border))),
            Row(mainAxisSize: MainAxisSize.min, children: [
              CircleAvatar(
                radius: 10,
                backgroundColor:
                    Color(i <= _step ? Brand.royal : Brand.border),
                child: Text('${i + 1}',
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: i <= _step
                            ? Colors.white
                            : const Color(Brand.muted))),
              ),
              const SizedBox(width: 5),
              Text(labels[i],
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          i == _step ? FontWeight.w700 : FontWeight.w500,
                      color: Color(i <= _step ? Brand.navy : Brand.muted))),
            ]),
          ],
        ],
      ),
    );
  }

  Widget _question(String q, String sub) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(q,
            style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Color(Brand.navy))),
        const SizedBox(height: 4),
        Text(sub,
            style: const TextStyle(
                fontSize: 13, color: Color(Brand.secondary), height: 1.4)),
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _optionCard({
    required bool selected,
    required String title,
    required String sub,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFEFF4FF) : Colors.white,
          borderRadius: BorderRadius.circular(Brand.cardRadius),
          border: Border.all(
              color: Color(selected ? Brand.royal : Brand.border),
              width: selected ? 1.6 : 1),
        ),
        child: Row(
          children: [
            Icon(
                selected
                    ? PhosphorIconsFill.checkCircle
                    : PhosphorIconsRegular.circle,
                size: 22,
                color: Color(selected ? Brand.royal : Brand.muted)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Color(Brand.navy))),
                  const SizedBox(height: 2),
                  Text(sub,
                      style: const TextStyle(
                          fontSize: 12, color: Color(Brand.muted))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return FilterChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: const Color(0xFFDCE6FF),
      checkmarkColor: const Color(Brand.royal),
    );
  }

  List<Widget> _stepStates() {
    final states = _meta!.states;
    return [
      _question('Aap kis rajya me tender dhundh rahe hain?',
          'Sirf chune hue kshetra ke tender Home par dikhenge aur unhi ki suchna (notification) milegi.'),
      _optionCard(
        selected: _allIndia,
        title: 'Pure Bharat me',
        sub: 'Sabhi rajyon ke tender dikhaiye',
        onTap: () => setState(() => _allIndia = true),
      ),
      _optionCard(
        selected: !_allIndia,
        title: 'Kuch rajya chuniye',
        sub: 'Ek ya zyada rajya chun sakte hain',
        onTap: () => setState(() => _allIndia = false),
      ),
      if (!_allIndia)
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: states
              .map((s) => _chip('${s.name} (${s.count})', _states.contains(s.name),
                  () => setState(() {
                        if (_states.contains(s.name)) {
                          _states.remove(s.name);
                        } else {
                          _states.add(s.name);
                        }
                        // Rajya badla to uske purane jila/city chunav saaf
                        _districts.clear();
                        _cities.clear();
                      })))
              .toList(),
        ),
    ];
  }

  List<Widget> _stepDistricts() {
    final m = _meta!;
    return [
      _question('Kin jilon me tender chahiye?',
          'Chune hue rajyon ke jile — jin jilon me live tender hain, wahi diye gaye hain.'),
      _optionCard(
        selected: _allDistricts,
        title: 'Sabhi Jilon Me',
        sub: 'Chune hue sabhi rajyon ke saare jile',
        onTap: () => setState(() => _allDistricts = true),
      ),
      _optionCard(
        selected: !_allDistricts,
        title: 'Kuch jile chuniye',
        sub: 'Ek ya zyada jile chun sakte hain',
        onTap: () => setState(() => _allDistricts = false),
      ),
      if (!_allDistricts)
        for (final st in _states) ...[
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 8),
            child: Text(st,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(Brand.navy))),
          ),
          if ((m.districtsByState[st] ?? const []).isEmpty)
            const Text(
                'Is rajya ke jilon ki jaankari abhi uplabdh nahi — is rajya ke sabhi jile lagu honge.',
                style: TextStyle(fontSize: 12, color: Color(Brand.muted)))
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: (m.districtsByState[st] ?? const <MetaItem>[])
                  .map((d) => _chip(
                      '${d.name} (${d.count})', _districts.contains(d.name),
                      () => setState(() {
                            if (_districts.contains(d.name)) {
                              _districts.remove(d.name);
                            } else {
                              _districts.add(d.name);
                            }
                          })))
                  .toList(),
            ),
        ],
    ];
  }

  List<Widget> _stepCities() {
    final cities = _cityOptions;
    return [
      _question('Kin cities me tender chahiye?',
          'City ki jaankari portalon se jitni milti hai, usi ke hisaab se chunav hai.'),
      _optionCard(
        selected: _allCities,
        title: 'Sabhi Cities Me',
        sub: 'Chune hue jilon/rajyon ki saari cities',
        onTap: () => setState(() => _allCities = true),
      ),
      if (cities.isNotEmpty) ...[
        _optionCard(
          selected: !_allCities,
          title: 'Kuch cities chuniye',
          sub: 'Ek ya zyada city chun sakte hain',
          onTap: () => setState(() => _allCities = false),
        ),
        if (!_allCities)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: cities
                .map((c) => _chip('${c.name} (${c.count})', _cities.contains(c.name),
                    () => setState(() {
                          if (_cities.contains(c.name)) {
                            _cities.remove(c.name);
                          } else {
                            _cities.add(c.name);
                          }
                        })))
                .toList(),
          ),
      ] else
        const Text(
            'Chune hue rajyon ke liye city ki jaankari abhi uplabdh nahi hai — sabhi cities lagu hongi.',
            style: TextStyle(
                fontSize: 13, color: Color(Brand.secondary), height: 1.4)),
    ];
  }

  List<Widget> _stepSectors() {
    final sectors = _meta!.sectors;
    return [
      _question('Aapke kaam ki categories chuniye',
          'Inhi categories ke tender Home par pehle dikhenge aur naye tender ki suchna milegi.'),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: sectors
            .map((s) => _chip(s.label, _sectors.contains(s.key),
                () => setState(() {
                      if (_sectors.contains(s.key)) {
                        _sectors.remove(s.key);
                      } else {
                        _sectors.add(s.key);
                      }
                    })))
            .toList(),
      ),
      if (_sectors.isEmpty)
        const Padding(
          padding: EdgeInsets.only(top: 12),
          child: Text('Aage badhne ke liye kam se kam ek category chuniye.',
              style: TextStyle(fontSize: 12, color: Color(Brand.danger))),
        ),
    ];
  }

  Widget _bottomBar() {
    final last = _step == 3;
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      child: Row(
        children: [
          if (_step > 0)
            OutlinedButton(
              onPressed: _saving ? null : _back,
              style: OutlinedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(Brand.buttonRadius)),
              ),
              child: const Text('Peeche'),
            ),
          if (_step > 0) const SizedBox(width: 10),
          Expanded(
            child: ElevatedButton(
              onPressed: _saving || !_canNext
                  ? null
                  : (last ? _save : _next),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(Brand.royal),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(Brand.buttonRadius)),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : Text(last ? 'Save Kijiye' : 'Aage Badhiye',
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}
