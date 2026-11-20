import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../api.dart';
import '../main.dart';
import '../models.dart';
import '../session.dart';
import '../utils.dart';
import 'login.dart';

/// BidMitra Agent — chhota interactive parichay (TRIAL).
/// User ka sudhaar (2026-11-20): awaaz NAHI, sirf 2 sawal (rajya + category),
/// phir live reveal aur CTA. Splash ke baad pehle choice screen aati hai —
/// Introduction dekhna hai ya seedha app me jana hai. Profile se bhi
/// kabhi bhi dobara dekha ja sakta hai (fromProfile: true).
/// Hatana ho to ye file + main.dart/profile.dart ke route hata do.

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

Future<void> _markIntroSeen() async {
  try {
    final p = await SharedPreferences.getInstance();
    await p.setBool('bm_agent_intro_v1', true);
    await p.setBool('bm_onboarded_v1', true);
  } catch (_) {}
}

/// Splash ke baad ka vikalp — Introduction ya seedha app.
class IntroChoiceScreen extends StatelessWidget {
  const IntroChoiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 198,
                height: 198,
                decoration: BoxDecoration(
                    color: const Color(Brand.tint),
                    shape: BoxShape.circle,
                    border:
                        Border.all(color: const Color(Brand.teal), width: 3)),
                child: ClipOval(
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Image.asset('assets/agent/mascot.png',
                        fit: BoxFit.contain),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text('Namaste! Main hoon BidMitra Agent',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: Color(Brand.navy))),
              const SizedBox(height: 8),
              const Text(
                  '30 second me dikhata hoon ki BidMitra aapke liye kya kar sakta hai — ya seedha app me chaliye.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 13.5,
                      height: 1.55,
                      color: Color(Brand.secondary))),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const AgentIntroScreen()));
                  },
                  icon: const Icon(PhosphorIconsFill.playCircle, size: 20),
                  label: const Text('Introduction Dekhiye',
                      style:
                          TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(Brand.royal),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(Brand.buttonRadius))),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () async {
                    await _markIntroSeen();
                    if (!context.mounted) return;
                    Navigator.pushReplacement(context,
                        MaterialPageRoute(builder: (_) => const MainShell()));
                  },
                  style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(Brand.navy),
                      side: const BorderSide(color: Color(Brand.border)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(Brand.buttonRadius))),
                  child: const Text('Seedha App Me Jayiye',
                      style:
                          TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bubble {
  final bool agent;
  final String text;
  const _Bubble(this.agent, this.text);
}

class AgentIntroScreen extends StatefulWidget {
  final bool fromProfile;
  const AgentIntroScreen({super.key, this.fromProfile = false});

  @override
  State<AgentIntroScreen> createState() => _AgentIntroScreenState();
}

class _AgentIntroScreenState extends State<AgentIntroScreen> {
  final List<_Bubble> _bubbles = [];
  final ScrollController _scroll = ScrollController();
  bool _typing = false;
  String _pose = 'assets/agent/mascot.png';
  // phase: greet, state, sector, reveal, cta, wait
  String _phase = 'wait';
  AppMeta? _meta;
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
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadMeta() async {
    try {
      final m = await fetchMeta();
      if (mounted) setState(() => _meta = m);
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

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _say(String text, {String? pose, int delayMs = 550}) async {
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
  }

  void _userSays(String text) {
    setState(() => _bubbles.add(_Bubble(false, text)));
    _scrollDown();
  }

  Future<void> _start() async {
    await _say(
        'Namaste! Main hoon aapka BidMitra Agent — sarkari tender ki duniya me aapka saathi, bid se jeet tak.',
        pose: 'assets/agent/mascot.png',
        delayMs: 350);
    await _say(
        'Bas 2 sawal puchunga, phir aapke kaam ki ek khaas baat dikhata hoon.',
        delayMs: 300);
    if (mounted) setState(() => _phase = 'greet');
  }

  Future<void> _askState() async {
    setState(() => _phase = 'wait');
    await _say('Pehla sawal — aap kis rajya se tender bharte hain?',
        pose: 'assets/agent/mascot.png');
    if (mounted) setState(() => _phase = 'state');
  }

  Future<void> _pickState(String name) async {
    _state = name;
    _userSays(name);
    setState(() => _phase = 'wait');
    await _say(
        'Badhiya! $name note kar liya. Dusra sawal — aap kis kaam ke tender dhoondhte hain?',
        pose: 'assets/agent/mascot.png');
    if (mounted) setState(() => _phase = 'sector');
  }

  Future<void> _pickSector(SectorItem s) async {
    _sector = s;
    _userSays(s.label);
    setState(() => _phase = 'wait');
    await _say('Bahut badhiya chunav! Ek second rukiye, kuch dikhata hoon…',
        pose: 'assets/agent/mascot.png');
    int? combo, sectorTotal;
    try {
      final results = await Future.wait([
        fetchTenders(state: _state, sector: s.key, limit: 1),
        fetchTenders(sector: s.key, limit: 1),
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
        'Kya aapko pata hai? Is samay aapke rajya me is category ke itne tender LIVE hain — aur poore Bharat me hazaron chal rahe hain. Jo tender samay par pata hi na chale, usme bina lade haar pakki hai.',
        delayMs: 300);
    if (mounted) setState(() => _phase = 'reveal');
  }

  Future<void> _revealNext() async {
    setState(() => _phase = 'wait');
    await _say(
        'Isiliye hai BidMitra — roz aapki category ke naye tender seedha aapke phone par, band hone se pehle chetaavni, aur bid bharne me expert madad. Agli baar ek bhi tender nahi chhootega!',
        pose: 'assets/agent/mascot.png');
    if (mounted) setState(() => _phase = 'cta');
  }

  Future<void> _finish({required bool join}) async {
    await _markIntroSeen();
    try {
      final p = await SharedPreferences.getInstance();
      if (_state != null) await p.setString('bm_agent_state', _state!);
      if (_sector != null) {
        await p.setString('bm_agent_sector', _sector!.key);
      }
    } catch (_) {}
    if (!mounted) return;
    if (widget.fromProfile) {
      Navigator.pop(context);
      return;
    }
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
    await _markIntroSeen();
    if (!mounted) return;
    if (widget.fromProfile) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const MainShell()));
    }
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
        child: Container(
          width: 128,
          height: 128,
          decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: const Color(Brand.teal), width: 2.5),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x1A101E3B),
                    blurRadius: 10,
                    offset: Offset(0, 4))
              ]),
          child: ClipOval(
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                child: Image.asset(_pose,
                    key: ValueKey(_pose), fit: BoxFit.contain),
              ),
            ),
          ),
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
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
      ),
    );
  }

  Widget _answerArea() {
    Widget child;
    switch (_phase) {
      case 'greet':
        child = _bigButton('Chaliye, shuru karte hain', _askState);
        break;
      case 'state':
        final top = _states.take(6).toList();
        child = Wrap(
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
        );
        break;
      case 'sector':
        child = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 176,
              child: GridView.count(
                crossAxisCount: 3,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.78,
                children: _sectors
                    .map((s) => InkWell(
                          onTap: () => _pickSector(s),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border.all(
                                    color: const Color(Brand.border)),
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
            ),
            const SizedBox(height: 7),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(PhosphorIconsRegular.caretDown,
                    size: 14, color: Color(Brand.muted)),
                SizedBox(width: 4),
                Text('Aur categories ke liye neeche scroll kijiye',
                    style:
                        TextStyle(fontSize: 11.5, color: Color(Brand.muted))),
              ],
            ),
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
      case 'cta':
        child = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _perk(PhosphorIconsRegular.bellRinging,
                'Roz naye tender — aapki category ke, seedha phone par'),
            _perk(PhosphorIconsRegular.clock,
                'Band hone se pehle chetaavni — tender nahi chhootega'),
            _perk(PhosphorIconsRegular.handshake,
                'Expert madad — bid bharne tak saath'),
            const SizedBox(height: 8),
            _bigButton(
                'BidMitra Join Kijiye — Muft Hai', () => _finish(join: true)),
            TextButton(
              onPressed: () => _finish(join: false),
              child: const Text('Pehle tender dikhaiye',
                  style: TextStyle(
                      color: Color(Brand.royal), fontWeight: FontWeight.w600)),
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

  Widget _perk(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          Icon(icon, size: 19, color: const Color(Brand.teal)),
          const SizedBox(width: 9),
          Expanded(
              child: Text(text,
                  style:
                      const TextStyle(fontSize: 13, color: Color(Brand.navy)))),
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
              child: _countBox(combo,
                  '${_state ?? 'Aapke rajya'} me\n${_sector?.label ?? ''}')),
          Container(width: 1, height: 56, color: Colors.white24),
          Expanded(
              child: _countBox(
                  sectorTotal, 'Poore Bharat me\n${_sector?.label ?? ''}')),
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
