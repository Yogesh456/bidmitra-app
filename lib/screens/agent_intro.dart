import 'dart:async';
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';
import '../api.dart';
import '../main.dart';
import '../models.dart';
import '../session.dart';
import '../utils.dart';
import 'login.dart';

/// BidMitra Agent — interactive parichay (TRIAL, user ka order 2026-11-20).
/// Chat-style flow: agent sawal puchta hai (Bunty voice ke saath), user
/// chip se jawab deta hai; beech me uski category+rajya ke LIVE tender
/// ginati ka reveal aata hai. Chune hue rajya+category profile me save
/// hote hain. Pasand na aaye to ye file + main.dart ka route hata dena
/// kaafi hai — baaki app par koi asar nahi.
class AgentIntroScreen extends StatefulWidget {
  const AgentIntroScreen({super.key});

  @override
  State<AgentIntroScreen> createState() => _AgentIntroScreenState();
}

class _Bubble {
  final bool agent;
  final String text;
  const _Bubble(this.agent, this.text);
}

final _fallbackSectors = <SectorItem>[
  SectorItem('civil', 'Civil Construction', 0),
  SectorItem('electrical', 'Electrical', 0),
  SectorItem('it', 'IT & Electronics', 0),
  SectorItem('industrial', 'Industrial', 0),
  SectorItem('medical', 'Medical', 0),
  SectorItem('transport', 'Transportation', 0),
  SectorItem('printing', 'Printing', 0),
  SectorItem('furniture', 'Furniture', 0),
  SectorItem('security', 'Security', 0),
  SectorItem('agriculture', 'Agriculture', 0),
  SectorItem('education', 'Education', 0),
  SectorItem('solar', 'Solar Energy', 0),
  SectorItem('water', 'Water Supply', 0),
  SectorItem('manpower', 'Manpower', 0),
  SectorItem('textile', 'Textile', 0),
  SectorItem('food', 'Food & Catering', 0),
  SectorItem('consultancy', 'Consultancy', 0),
  SectorItem('other', 'Others', 0),
];

final _fallbackStates = <MetaItem>[
  MetaItem('Chhattisgarh', 0),
  MetaItem('Madhya Pradesh', 0),
  MetaItem('Maharashtra', 0),
  MetaItem('Uttar Pradesh', 0),
  MetaItem('Rajasthan', 0),
  MetaItem('Gujarat', 0),
  MetaItem('Karnataka', 0),
  MetaItem('Tamil Nadu', 0),
  MetaItem('West Bengal', 0),
  MetaItem('Delhi', 0),
];

IconData _sectorIcon(String key) {
  switch (key) {
    case 'civil':
      return PhosphorIconsRegular.hardHat;
    case 'electrical':
      return PhosphorIconsRegular.lightning;
    case 'it':
      return PhosphorIconsRegular.desktop;
    case 'industrial':
      return PhosphorIconsRegular.factory;
    case 'medical':
      return PhosphorIconsRegular.firstAid;
    case 'transport':
      return PhosphorIconsRegular.truck;
    case 'printing':
      return PhosphorIconsRegular.printer;
    case 'furniture':
      return PhosphorIconsRegular.armchair;
    case 'security':
      return PhosphorIconsRegular.shieldCheck;
    case 'agriculture':
      return PhosphorIconsRegular.plant;
    case 'education':
      return PhosphorIconsRegular.graduationCap;
    case 'solar':
      return PhosphorIconsRegular.sun;
    case 'water':
      return PhosphorIconsRegular.drop;
    case 'manpower':
      return PhosphorIconsRegular.users;
    case 'textile':
      return PhosphorIconsRegular.tShirt;
    case 'food':
      return PhosphorIconsRegular.forkKnife;
    case 'consultancy':
      return PhosphorIconsRegular.briefcase;
    default:
      return PhosphorIconsRegular.dotsThree;
  }
}

class _AgentIntroScreenState extends State<AgentIntroScreen> {
  final List<_Bubble> _bubbles = [];
  final ScrollController _scroll = ScrollController();
  final AudioPlayer _player = AudioPlayer();
  bool _typing = false;
  bool _sound = true;
  String _pose = 'assets/agent/hero.png';
  // phase: intro, state, stateAck, sector, sectorAck, source, preReveal,
  // reveal, knew, knewAck, applied, appliedAck, solution, trust, cta, done
  String _phase = 'intro';
  AppMeta? _meta;
  AppStats? _stats;
  String? _state;
  SectorItem? _sector;
  int? _comboCount;
  int? _sectorCount;

  @override
  void initState() {
    super.initState();
    _loadMeta();
    _start();
  }

  @override
  void dispose() {
    _player.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadMeta() async {
    try {
      final m = await fetchMeta();
      if (mounted) setState(() => _meta = m);
    } catch (_) {
      // fallback soochi chalegi
    }
    try {
      final s = await fetchStats();
      if (mounted) setState(() => _stats = s);
    } catch (_) {}
  }

  List<MetaItem> get _states {
    final s = _meta?.states ?? const <MetaItem>[];
    return s.isNotEmpty ? s : _fallbackStates;
  }

  List<SectorItem> get _sectors {
    final s = _meta?.sectors ?? const <SectorItem>[];
    return s.isNotEmpty ? s : _fallbackSectors;
  }

  Future<void> _play(String file) async {
    if (!_sound) return;
    try {
      await _player.stop();
      await _player.play(AssetSource('audio/$file'));
    } catch (_) {
      // awaaz na baje to flow nahi rukta
    }
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut);
      }
    });
  }

  /// Agent ki baat — pehle typing dots, phir bubble + awaaz.
  Future<void> _say(String text, String audio,
      {String? pose, int delayMs = 650}) async {
    if (!mounted) return;
    if (pose != null) setState(() => _pose = pose);
    setState(() => _typing = true);
    _scrollDown();
    await Future.delayed(Duration(milliseconds: delayMs));
    if (!mounted) return;
    setState(() {
      _typing = false;
      _bubbles.add(_Bubble(true, text));
    });
    _scrollDown();
    _play(audio);
  }

  void _userSays(String text) {
    setState(() => _bubbles.add(_Bubble(false, text)));
    _scrollDown();
  }

  Future<void> _start() async {
    await _say(
        'Namaste! Main hoon aapka BidMitra Agent. Sarkari tender ki duniya me aapka saathi — bid se jeet tak.',
        'l01.mp3',
        pose: 'assets/agent/hero.png',
        delayMs: 400);
    await Future.delayed(const Duration(milliseconds: 900));
    await _say(
        'Ek minute dijiye, pehle aapko thoda jaan loon — phir dikhata hoon kuch aisa, jo shayad aapko aaj tak pata hi nahi chala.',
        'l02.mp3',
        delayMs: 350);
    if (mounted) setState(() => _phase = 'introDone');
  }

  Future<void> _askState() async {
    setState(() => _phase = 'wait');
    await _say('Pehle ye batayiye — aap kis rajya se tender bharte hain?',
        'l03.mp3',
        pose: 'assets/agent/thinking.png');
    if (mounted) setState(() => _phase = 'state');
  }

  Future<void> _pickState(String name) async {
    _state = name;
    _userSays(name);
    setState(() => _phase = 'wait');
    await _say('Badhiya! Aapka rajya note kar liya.', 'l04.mp3',
        pose: 'assets/agent/smile.png');
    await _say('Aur aap kis kaam ke tender dhoondhte hain?', 'l05.mp3',
        pose: 'assets/agent/thinking.png', delayMs: 400);
    if (mounted) setState(() => _phase = 'sector');
  }

  Future<void> _pickSector(SectorItem s) async {
    _sector = s;
    _userSays(s.label);
    setState(() => _phase = 'wait');
    await _say('Bahut badhiya chunav! Ye category bhi note kar li.', 'l06.mp3',
        pose: 'assets/agent/smile.png');
    await _say(
        'Ek sachha jawab dijiyega — abhi aapko naye tender ki khabar milti kaise hai?',
        'l07.mp3',
        pose: 'assets/agent/thinking.png',
        delayMs: 400);
    if (mounted) setState(() => _phase = 'source');
  }

  Future<void> _pickSource(String label) async {
    _userSays(label);
    setState(() => _phase = 'wait');
    await _say('Samajh gaya. Ab ek minute rukiye… main aapko kuch dikhata hoon.',
        'l08.mp3',
        pose: 'assets/agent/laptop.png');
    // Reveal ke asli number — live API se
    int? combo, sectorTotal;
    try {
      final results = await Future.wait([
        fetchTenders(state: _state, sector: _sector?.key, limit: 1),
        fetchTenders(sector: _sector?.key, limit: 1),
      ]);
      combo = results[0].total;
      sectorTotal = results[1].total;
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _comboCount = combo;
      _sectorCount = sectorTotal;
    });
    await _say(
        'Kya aapko pata hai? Sirf aapke rajya me hi is category ke itne tender is samay LIVE hain — aur poore Bharat me to hazaron chal rahe hain!',
        'l09.mp3',
        pose: 'assets/agent/laptop.png',
        delayMs: 300);
    if (mounted) setState(() => _phase = 'reveal');
  }

  Future<void> _revealNext() async {
    setState(() => _phase = 'wait');
    await _say(
        'Ab sach batayiye — in tenderon me se aapko kitno ke baare me samay par pata chala tha?',
        'l10.mp3',
        pose: 'assets/agent/thinking.png');
    if (mounted) setState(() => _phase = 'knew');
  }

  Future<void> _pickKnew(String label, String branch) async {
    _userSays(label);
    setState(() => _phase = 'wait');
    if (branch == 'none') {
      await _say(
          'Ghabraiye mat — akele aap nahi hain. Zyadaatar contractoron ka yahi haal hai. Portal itne saare hain, roz dekhna kisi ke bas ka nahi.',
          'l11.mp3',
          pose: 'assets/agent/smile.png');
    } else if (branch == 'few') {
      await _say(
          'Sochiye — jo pata chale, unhi me ladai hoti hai. Jo tender pata hi nahi chala, usme to bina lade hi haar ho gayi.',
          'l12.mp3',
          pose: 'assets/agent/thinking.png');
    } else {
      await _say(
          'Wah, aap to pehle se tez hain! BidMitra aapko aur tez banayega — band hone ki chetaavni aur expert madad ke saath.',
          'l13.mp3',
          pose: 'assets/agent/excited.png');
    }
    await _say('Aur ek baat — inme se kitno me aapne sach me apply kiya?',
        'l14.mp3',
        pose: 'assets/agent/thinking.png', delayMs: 400);
    if (mounted) setState(() => _phase = 'applied');
  }

  Future<void> _pickApplied(String label) async {
    _userSays(label);
    setState(() => _phase = 'wait');
    await _say(
        'Jaankari aadhi, to mauka aadha. Tender jeetne ki pehli seedhi hai — tender ka samay par pata chalna.',
        'l15.mp3',
        pose: 'assets/agent/smile.png');
    await _say(
        'Isiliye bana hai BidMitra. Roz aapki category ke naye tender, seedha aapke phone par. Tender band hone se pehle chetaavni. Aur bid bharne me atkein, to expert team ka saath.',
        'l16.mp3',
        pose: 'assets/agent/clipboard.png',
        delayMs: 400);
    if (mounted) setState(() => _phase = 'solution');
  }

  Future<void> _solutionNext() async {
    setState(() => _phase = 'wait');
    final total = _stats?.totalLive;
    final states = _stats?.statesCovered;
    await _say(
        total != null
            ? '$total se zyada live tender, $states rajya aur 55 portal — ye mehnat roz hoti hai, taaki aapko sirf apne kaam par dhyaan dena pade.'
            : 'Pandrah hazaar se zyada live tender, chhattis rajya aur pachpan portal — ye mehnat roz hoti hai, taaki aapko sirf apne kaam par dhyaan dena pade.',
        'l17.mp3',
        pose: 'assets/agent/hero.png');
    await _say(
        'To tay raha — agli baar aapki category ka ek bhi tender aapse nahi chhootega. Tender chhoota, to samjho mauka chhoota. Ab nahi chhootega!',
        'l18.mp3',
        pose: 'assets/agent/excited.png',
        delayMs: 400);
    if (mounted) setState(() => _phase = 'cta');
  }

  Future<void> _finish({required bool join}) async {
    try {
      await _player.stop();
    } catch (_) {}
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool('bm_agent_intro_v1', true);
      await p.setBool('bm_onboarded_v1', true);
      if (_state != null) await p.setString('bm_agent_state', _state!);
      if (_sector != null) {
        await p.setString('bm_agent_sector', _sector!.key);
      }
    } catch (_) {}
    if (!mounted) return;
    if (join && !session.isLoggedIn) {
      final r = await Navigator.push<bool>(
          context, MaterialPageRoute(builder: (_) => const LoginScreen()));
      if (!mounted) return;
      if (r == true) await _applyProfile();
      if (!mounted) return;
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const MainShell()));
    } else {
      if (join) await _applyProfile();
      if (!mounted) return;
      Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (_) => join
                  ? const MainShell()
                  : MainShell(initialTab: 1, exploreSector: _sector?.key)));
    }
  }

  /// Chune hue rajya/category profile me — sirf khaali jagah par.
  Future<void> _applyProfile() async {
    if (!session.isLoggedIn || session.token == null) return;
    final u = session.user;
    if (u == null) return;
    final fields = <String, dynamic>{};
    if (u.state.isEmpty && _state != null) fields['state'] = _state;
    if (u.sectors.isEmpty && _sector != null) {
      fields['sectors'] = [_sector!.key];
    }
    if (fields.isEmpty) return;
    try {
      await saveProfile(session.token!, fields);
      await session.refresh();
    } catch (_) {}
  }

  Future<void> _skip() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool('bm_agent_intro_v1', true);
      await p.setBool('bm_onboarded_v1', true);
    } catch (_) {}
    try {
      await _player.stop();
    } catch (_) {}
    if (!mounted) return;
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => const MainShell()));
  }

  void _showAllStates() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => _StateSheet(
          states: _states,
          onPick: (name) {
            Navigator.pop(context);
            _pickState(name);
          }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      body: SafeArea(
        child: Column(
          children: [
            _topBar(),
            _poseHeader(),
            Expanded(
              child: ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
                itemCount: _bubbles.length + (_typing ? 1 : 0),
                itemBuilder: (_, i) {
                  if (i >= _bubbles.length) return _typingBubble();
                  return _bubbleView(_bubbles[i]);
                },
              ),
            ),
            _answerArea(),
          ],
        ),
      ),
    );
  }

  Widget _topBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 2),
      child: Row(
        children: [
          const Text('BidMitra Agent',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(Brand.navy))),
          const Spacer(),
          IconButton(
            onPressed: () async {
              setState(() => _sound = !_sound);
              if (!_sound) {
                try {
                  await _player.stop();
                } catch (_) {}
              }
            },
            icon: Icon(
                _sound
                    ? PhosphorIconsRegular.speakerHigh
                    : PhosphorIconsRegular.speakerSlash,
                size: 21,
                color: const Color(Brand.secondary)),
          ),
          TextButton(
            onPressed: _skip,
            child: const Text('Skip',
                style: TextStyle(
                    color: Color(Brand.muted), fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _poseHeader() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      height: 148,
      decoration: BoxDecoration(
          color: const Color(Brand.tint),
          borderRadius: BorderRadius.circular(Brand.cardRadius)),
      child: Center(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          child: Image.asset(_pose,
              key: ValueKey(_pose), height: 140, fit: BoxFit.contain),
        ),
      ),
    );
  }

  Widget _bubbleView(_Bubble b) {
    if (!b.agent) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(bottom: 8, left: 60),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          decoration: BoxDecoration(
              color: const Color(Brand.royal),
              borderRadius: BorderRadius.circular(14)),
          child: Text(b.text,
              style: const TextStyle(color: Colors.white, fontSize: 13.5)),
        ),
      );
    }
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8, right: 46),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: const Color(Brand.border)),
            borderRadius: BorderRadius.circular(14)),
        child: Text(b.text,
            style: const TextStyle(
                fontSize: 13.5, height: 1.5, color: Color(Brand.navy))),
      ),
    );
  }

  Widget _typingBubble() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: const Color(Brand.border)),
            borderRadius: BorderRadius.circular(14)),
        child: const Text('•••',
            style: TextStyle(
                color: Color(Brand.muted),
                fontSize: 13,
                fontWeight: FontWeight.w800,
                letterSpacing: 2)),
      ),
    );
  }

  Widget _bigButton(String label, VoidCallback onTap) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
            backgroundColor: const Color(Brand.royal),
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Brand.buttonRadius))),
        child: Text(label,
            style:
                const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
      ),
    );
  }

  Widget _answerArea() {
    Widget child;
    switch (_phase) {
      case 'introDone':
        child = _bigButton('Chaliye, shuru karte hain', _askState);
        break;
      case 'state':
        final top = _states.take(6).toList();
        child = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ...top.map((s) => ActionChip(
                      label: Text(s.name),
                      onPressed: () => _pickState(s.name),
                    )),
                ActionChip(
                  label: const Text('Sabhi rajya dekho…'),
                  onPressed: _showAllStates,
                ),
              ],
            ),
          ],
        );
        break;
      case 'sector':
        child = SizedBox(
          height: 168,
          child: GridView.count(
            crossAxisCount: 3,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.55,
            children: _sectors
                .map((s) => InkWell(
                      onTap: () => _pickSector(s),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        decoration: BoxDecoration(
                            color: Colors.white,
                            border:
                                Border.all(color: const Color(Brand.border)),
                            borderRadius: BorderRadius.circular(12)),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(_sectorIcon(s.key),
                                size: 20, color: const Color(Brand.royal)),
                            const SizedBox(height: 4),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              child: Text(s.label,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Color(Brand.navy))),
                            ),
                          ],
                        ),
                      ),
                    ))
                .toList(),
          ),
        );
        break;
      case 'source':
        child = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _optionButton('Khud portal / akhbaar dekhta hoon',
                () => _pickSource('Khud portal dekhta hoon')),
            _optionButton(
                'Koi dost / agent bata deta hai', () => _pickSource('Koi bata deta hai')),
            _optionButton('Kai baar pata hi nahi chalta',
                () => _pickSource('Kai baar pata hi nahi chalta')),
          ],
        );
        break;
      case 'reveal':
        child = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _revealCard(),
            const SizedBox(height: 10),
            _bigButton('Aage', _revealNext),
          ],
        );
        break;
      case 'knew':
        child = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _optionButton('Ek bhi nahi', () => _pickKnew('Ek bhi nahi', 'none')),
            _optionButton('1–2 ke baare me', () => _pickKnew('1–2 ke baare me', 'few')),
            _optionButton('Kuchh ke baare me', () => _pickKnew('Kuchh ke baare me', 'few')),
            _optionButton('Lagbhag sab ke baare me',
                () => _pickKnew('Lagbhag sab ke baare me', 'most')),
          ],
        );
        break;
      case 'applied':
        child = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _optionButton('Ek me bhi nahi', () => _pickApplied('Ek me bhi nahi')),
            _optionButton('1–2 me', () => _pickApplied('1–2 me')),
            _optionButton('Kai me kiya', () => _pickApplied('Kai me kiya')),
          ],
        );
        break;
      case 'solution':
        child = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _perk(PhosphorIconsRegular.bellRinging,
                'Roz naye tender — aapki category ke, seedha phone par'),
            _perk(PhosphorIconsRegular.clock,
                'Band hone se pehle chetaavni — tender nahi chhootega'),
            _perk(PhosphorIconsRegular.handshake,
                'Expert madad — bid bharne tak saath'),
            const SizedBox(height: 6),
            _bigButton('Aage', _solutionNext),
          ],
        );
        break;
      case 'cta':
        child = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _bigButton(
                'BidMitra Join Kijiye — Muft Hai', () => _finish(join: true)),
            TextButton(
              onPressed: () => _finish(join: false),
              child: const Text('Pehle tender dikhaiye',
                  style: TextStyle(
                      color: Color(Brand.royal),
                      fontWeight: FontWeight.w600)),
            ),
          ],
        );
        break;
      default:
        child = const SizedBox(height: 8);
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(Brand.border)))),
      child: child,
    );
  }

  Widget _optionButton(String label, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
            foregroundColor: const Color(Brand.navy),
            side: const BorderSide(color: Color(Brand.border)),
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Brand.buttonRadius))),
        child: Text(label,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
      ),
    );
  }

  Widget _perk(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          Icon(icon, size: 19, color: const Color(Brand.teal)),
          const SizedBox(width: 9),
          Expanded(
              child: Text(text,
                  style: const TextStyle(
                      fontSize: 13, color: Color(Brand.navy)))),
        ],
      ),
    );
  }

  Widget _revealCard() {
    final combo = _comboCount;
    final sectorTotal = _sectorCount;
    if (combo == null || sectorTotal == null) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: const Color(Brand.navy),
            borderRadius: BorderRadius.circular(Brand.cardRadius)),
        child: const Text(
            'Is samay aapki category ke hazaron tender poore Bharat me LIVE hain!',
            textAlign: TextAlign.center,
            style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                height: 1.5)),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
          color: const Color(Brand.navy),
          borderRadius: BorderRadius.circular(Brand.cardRadius)),
      child: Row(
        children: [
          Expanded(
              child: _countBox(combo, '${_state ?? 'Aapke rajya'} me\n${_sector?.label ?? ''}')),
          Container(width: 1, height: 56, color: Colors.white24),
          Expanded(
              child: _countBox(sectorTotal, 'Poore Bharat me\n${_sector?.label ?? ''}')),
        ],
      ),
    );
  }

  Widget _countBox(int value, String label) {
    return Column(
      children: [
        TweenAnimationBuilder<int>(
          tween: IntTween(begin: 0, end: value),
          duration: const Duration(milliseconds: 1300),
          builder: (_, v, __) => Text('$v',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 27,
                  fontWeight: FontWeight.w800)),
        ),
        const SizedBox(height: 4),
        Text(label,
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: Color(0xFFB9C4DC), fontSize: 11.5, height: 1.4)),
      ],
    );
  }
}

class _StateSheet extends StatefulWidget {
  final List<MetaItem> states;
  final void Function(String) onPick;
  const _StateSheet({required this.states, required this.onPick});

  @override
  State<_StateSheet> createState() => _StateSheetState();
}

class _StateSheetState extends State<_StateSheet> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final list = widget.states
        .where((s) => s.name.toLowerCase().contains(_q.toLowerCase()))
        .toList();
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      builder: (_, controller) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: TextField(
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Apna rajya khojiye…',
                prefixIcon: Icon(PhosphorIconsRegular.magnifyingGlass),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _q = v),
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: controller,
              itemCount: list.length,
              itemBuilder: (_, i) => ListTile(
                title: Text(list[i].name),
                trailing: list[i].count > 0
                    ? Text('${list[i].count} tender',
                        style: const TextStyle(
                            color: Color(Brand.muted), fontSize: 12))
                    : null,
                onTap: () => widget.onPick(list[i].name),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
