import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../api.dart';
import '../bids.dart';
import '../models.dart';
import '../recent.dart';
import '../session.dart';
import '../utils.dart';
import '../widgets.dart';
import '../bookmarks.dart';
import 'business_profile.dart';
import 'chat.dart';
import 'login.dart';
import 'plans.dart';

class TenderDetailsScreen extends StatefulWidget {
  final Tender tender;
  const TenderDetailsScreen({super.key, required this.tender});

  @override
  State<TenderDetailsScreen> createState() => _TenderDetailsScreenState();
}

class _TenderDetailsScreenState extends State<TenderDetailsScreen>
    with SingleTickerProviderStateMixin {
  late Tender _t;
  bool _refreshing = true;
  String? _aiText;
  bool _aiLoading = false;

  /// Blueprint Screen 07 — 8 tabs
  late final TabController _tabs;
  List<Tender> _similar = [];
  bool _similarLoaded = false;

  static const _tabNames = [
    'Overview',
    'Eligibility',
    'Documents',
    'Dates',
    'Corrigendum',
    'Results',
    'Contact',
    'Similar',
  ];

  @override
  void initState() {
    super.initState();
    _t = widget.tender;
    _tabs = TabController(length: _tabNames.length, vsync: this);
    _tabs.addListener(() {
      if (_tabs.index == 7 && !_similarLoaded) _loadSimilar();
    });
    recentTenders.record(widget.tender);
    _refresh();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _loadSimilar() async {
    _similarLoaded = true;
    try {
      final page =
          await fetchTenders(sector: _t.sector, sort: 'closing', limit: 7);
      if (!mounted) return;
      setState(() {
        _similar =
            page.tenders.where((x) => x.id != _t.id).take(6).toList();
      });
    } catch (_) {
      // Similar na mile to tab khaali sandesh dikhayega
    }
  }

  Future<void> _refresh() async {
    try {
      final fresh = await fetchTender(widget.tender.id);
      if (mounted) setState(() => _t = fresh);
    } catch (_) {
      // purana data hi kaafi hai
    }
    if (mounted) setState(() => _refreshing = false);
  }

  Future<void> _openPortal() async {
    final url = _t.portalUrl;
    if (url == null || url.isEmpty) {
      _snack('Is tender ka portal link nahi mila.');
      return;
    }
    final uri = Uri.tryParse(url);
    if (uri == null || !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      _snack('Link khul nahi paya — $url');
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _toggleSave() async {
    if (!await requireLogin(context)) return;
    await bookmarks.toggle(_t);
    _snack(bookmarks.contains(_t.id)
        ? 'Tender save ho gaya'
        : 'Tender saved se hataya gaya');
  }

  /// AI Assistant — tender ko saral Hindi me samjhata hai (paid plan).
  Future<void> _aiExplain() async {
    if (!session.isLoggedIn) {
      await requireLogin(context);
      return;
    }
    if (!session.isPaid) {
      Navigator.push(
          context, MaterialPageRoute(builder: (_) => const PlansScreen()));
      return;
    }
    setState(() => _aiLoading = true);
    try {
      final text = await aiExplain(_t.id);
      if (!mounted) return;
      setState(() {
        _aiText = text;
        _aiLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _aiLoading = false);
      _snack(e is ApiException
          ? e.message
          : 'AI sankshep nahi ban paya. Dobara koshish kijiye.');
    }
  }

  AppBar _appBar() => AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(Brand.navy),
        title: const Text('Tender Details',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
        elevation: 0,
        shape: const Border(
            bottom: BorderSide(color: Color(Brand.border))),
      );

  /// Band tender ka roop — sirf naam khula, baaki dhundhla + login/plan ka raasta.
  Widget _lockedScaffold(Tender t) {
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: _appBar(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(Brand.cardRadius),
                border: Border.all(color: const Color(Brand.border))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.title,
                    style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Color(Brand.navy),
                        height: 1.35)),
                const SizedBox(height: 14),
                const BlurredBars(),
                const SizedBox(height: 10),
                const BlurredBars(),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AnimatedBuilder(
            animation: session,
            builder: (_, __) {
              final guest = !session.isLoggedIn;
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                    color: const Color(Brand.tint),
                    borderRadius: BorderRadius.circular(Brand.cardRadius)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Icon(PhosphorIconsRegular.lock,
                          size: 19, color: Color(Brand.royal)),
                      const SizedBox(width: 8),
                      Text(
                          guest
                              ? 'Details band hain'
                              : 'Free plan me details band hain',
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Color(Brand.navy))),
                    ]),
                    const SizedBox(height: 8),
                    Text(
                      guest
                          ? 'Is tender ki poori jaankari dekhne ke liye pehle login kijiye. Paid plan lene par neeche di gayi saari details khul jayengi.'
                          : 'Aapke Free plan me sirf tender ka naam dikhta hai. Paid plan me neeche di gayi saari details khul jati hain.',
                      style: const TextStyle(
                          fontSize: 13,
                          height: 1.55,
                          color: Color(Brand.secondary)),
                    ),
                    const SizedBox(height: 10),
                    ...const [
                      'Tender value aur EMD rakam',
                      'Band hone ki tithi aur samay',
                      'Vibhaag, sthan aur portal link',
                      'Tender documents',
                    ].map((x) => Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: Row(children: [
                            const Icon(PhosphorIconsFill.checkCircle,
                                size: 16, color: Color(Brand.teal)),
                            const SizedBox(width: 8),
                            Text(x,
                                style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(Brand.navy))),
                          ]),
                        )),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          if (guest) {
                            final r = await Navigator.push<bool>(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const LoginScreen()));
                            if (r == true && mounted) _refresh();
                          } else {
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const PlansScreen()));
                          }
                        },
                        style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(Brand.royal),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                    Brand.buttonRadius))),
                        child: Text(guest ? 'Login Kijiye' : 'Plans Dekhiye',
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 15)),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = _t;
    if (t.locked) return _lockedScaffold(t);
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: _appBar(),
      bottomNavigationBar: _bottomBar(t),
      body: Column(
        children: [
          _headerCard(t),
          Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabs,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelColor: const Color(Brand.royal),
              unselectedLabelColor: const Color(Brand.muted),
              indicatorColor: const Color(Brand.royal),
              labelStyle:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              unselectedLabelStyle: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w500),
              tabs: [for (final n in _tabNames) Tab(text: n)],
            ),
          ),
          const Divider(height: 1, color: Color(Brand.border)),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                _tabOverview(t),
                _tabEligibility(t),
                _tabDocuments(t),
                _tabDates(t),
                _tabCorrigendum(t),
                _tabResults(t),
                _tabContact(t),
                _tabSimilar(t),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Blueprint Screen 07 ka upari hissa — har tab ke upar sthir rehta hai:
  /// naam, vibhaag, sthan, bache din, mukhya rakam/EMD/tithiyan, srot + jaanch.
  Widget _headerCard(Tender t) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t.title,
              style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Color(Brand.navy),
                  height: 1.35)),
          const SizedBox(height: 4),
          Text(
            [t.org ?? '', t.place].where((e) => e.isNotEmpty).join(' • '),
            style: const TextStyle(fontSize: 12, color: Color(Brand.muted)),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Icon(PhosphorIconsRegular.clock,
                size: 15, color: Color(daysColor(t.daysLeft))),
            const SizedBox(width: 6),
            Text(daysText(t.daysLeft),
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(daysColor(t.daysLeft)))),
            const Spacer(),
            Text(t.sectorLabel,
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(Brand.royal))),
          ]),
          const SizedBox(height: 8),
          Row(
            children: [
              _miniStat('Anumanit Rakam', fmtInrFull(t.valueInr)),
              _miniStat('EMD', fmtInrFull(t.emdInr)),
              _miniStat('Band Hogi', fmtDate(t.closingAt)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Srot: ${t.portalName}  •  BidMitra par pehli jaanch: ${fmtDate(t.firstSeenAt)}',
            style: const TextStyle(fontSize: 12, color: Color(Brand.muted)),
          ),
          if (_refreshing)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text('Taaza jaankari laayi ja rahi hai…',
                  style: TextStyle(fontSize: 12, color: Color(Brand.muted))),
            ),
        ],
      ),
    );
  }

  Widget _miniStat(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 12, color: Color(Brand.muted))),
          const SizedBox(height: 2),
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(Brand.navy))),
        ],
      ),
    );
  }

  Widget _tabScroll(List<Widget> children) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: children,
    );
  }

  Widget _tabOverview(Tender t) {
    return _tabScroll([
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(Brand.cardRadius),
            border: Border.all(color: const Color(Brand.border))),
        child: Column(
          children: [
            _row('Vibhaag', t.org ?? '—'),
            _row('Rajya / Jila', '${t.state ?? '—'} / ${t.district ?? '—'}'),
            _row('Category', t.sectorLabel),
            _row('Anumanit Rakam', fmtInrFull(t.valueInr), bold: true),
            _row('EMD', fmtInrFull(t.emdInr)),
            _row('Tender Fee',
                'Portal par jaankari uplabdh hai'),
            _row('Prakashan Tithi', fmtDate(t.publishedAt)),
            _row('Band Hone Ki Tithi', fmtDate(t.closingAt), bold: true),
            _row('Ref No.', t.refNo ?? '—'),
            _row('Portal', t.portalName, last: true),
          ],
        ),
      ),
      const SizedBox(height: 12),
      _summaryBox(t),
      const SizedBox(height: 12),
      _aiBox(),
      const SizedBox(height: 12),
      _guidanceBox(),
      const SizedBox(height: 14),
      const Text(
        'Poori jaankari, documents aur bid jama karne ke liye sarkari portal par jaiye. Bid hamesha aadhikarik portal par hi bhari jati hai.',
        style: TextStyle(fontSize: 12, height: 1.5, color: Color(Brand.muted)),
      ),
    ]);
  }

  Widget _tabEligibility(Tender t) {
    return _tabScroll([
      _eligibilityBox(t),
      const SizedBox(height: 12),
      const Text(
        'Asli patrata ki shartein — turnover, anubhav, EMD chhoot (MSME/Startup) — tender document me di hoti hain. Documents tab se portal par jaakar NIT padhiye, ya Expert se eligibility jaanch karwaiye (Support sevayein).',
        style: TextStyle(fontSize: 12, height: 1.5, color: Color(Brand.muted)),
      ),
    ]);
  }

  Widget _tabDocuments(Tender t) {
    const aam = [
      'GST Registration',
      'PAN Card',
      'Udyam Registration',
      'ITR / Financial Statements',
      'Anubhav Praman Patra (Experience Certificate)',
      'EMD ka Saboot',
    ];
    return _tabScroll([
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(Brand.cardRadius),
            border: Border.all(color: const Color(Brand.border))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Tender Documents',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(Brand.navy))),
            const SizedBox(height: 6),
            const Text(
              'Is portal ne documents ki alag soochi prakashit nahi ki hai. Tender document (NIT), specifications aur BOQ aadhikarik portal par uplabdh hote hain.',
              style: TextStyle(
                  fontSize: 13, height: 1.55, color: Color(Brand.secondary)),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _openPortal,
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(Brand.royal),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(Brand.buttonRadius))),
                child: const Text('Portal Par Documents Dekhiye',
                    style:
                        TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(Brand.cardRadius),
            border: Border.all(color: const Color(Brand.border))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Aam Taur Par Maange Jaane Wale Documents',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(Brand.navy))),
            const SizedBox(height: 8),
            for (final d in aam)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(children: [
                  const Icon(PhosphorIconsRegular.fileText,
                      size: 16, color: Color(Brand.royal)),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(d,
                          style: const TextStyle(
                              fontSize: 13, color: Color(Brand.navy)))),
                ]),
              ),
            const Text(
              'Ye aam soochi hai — is tender ki pakki soochi NIT me hi milegi. Apne documents Document Vault me surakshit rakhiye.',
              style: TextStyle(fontSize: 12, color: Color(Brand.muted)),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      _guidanceBox(),
    ]);
  }

  Widget _tabDates(Tender t) {
    return _tabScroll([
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(Brand.cardRadius),
            border: Border.all(color: const Color(Brand.border))),
        child: Column(
          children: [
            _row('Prakashan Tithi', fmtDate(t.publishedAt)),
            _row('Bid Band Hone Ki Tithi', fmtDate(t.closingAt), bold: true),
            _row('Bache Din', daysText(t.daysLeft)),
            _row('BidMitra Par Pehli Jaanch', fmtDate(t.firstSeenAt),
                last: true),
          ],
        ),
      ),
      const SizedBox(height: 12),
      const Text(
        'Pre-bid meeting, bid khulne (technical/financial opening) ki tithiyan portal ke tender document me di hoti hain — hamare paas woh jaankari alag se uplabdh nahi hai.',
        style: TextStyle(fontSize: 12, height: 1.5, color: Color(Brand.muted)),
      ),
    ]);
  }

  Widget _infoTab(String title, String body) {
    return _tabScroll([
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(Brand.cardRadius),
            border: Border.all(color: const Color(Brand.border))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(Brand.navy))),
            const SizedBox(height: 6),
            Text(body,
                style: const TextStyle(
                    fontSize: 13,
                    height: 1.55,
                    color: Color(Brand.secondary))),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _openPortal,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(Brand.royal),
                  side: const BorderSide(color: Color(Brand.royal)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(Brand.buttonRadius)),
                ),
                child: const Text('Aadhikarik Portal Par Jaanchiye',
                    style:
                        TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              ),
            ),
          ],
        ),
      ),
    ]);
  }

  Widget _tabCorrigendum(Tender t) {
    return _infoTab('Corrigendum (Sudhaar Suchna)',
        'Is tender ke liye abhi tak koi corrigendum hamare paas darj nahi hai. Sudhaar suchna sabse pehle aadhikarik portal par aati hai — bid se pehle portal par ek baar avashya jaanchiye.');
  }

  Widget _tabResults(Tender t) {
    return _infoTab('Bid Results',
        'Is tender ka result abhi ghoshit nahi hua hai. Tender band hone ke baad result aadhikarik portal par prakashit hota hai — vijeta ka naam aur L1 rakam wahi milegi.');
  }

  Widget _tabContact(Tender t) {
    return _tabScroll([
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(Brand.cardRadius),
            border: Border.all(color: const Color(Brand.border))),
        child: Column(
          children: [
            _row('Vibhaag / Sangathan', t.org ?? '—'),
            _row('Sthan', t.place.isEmpty ? '—' : t.place),
            _row('Portal', t.portalName, last: true),
          ],
        ),
      ),
      const SizedBox(height: 12),
      const Text(
        'Kharid vibhaag ke sampark vivaran (naam, phone, email) tender document me diye hote hain. Koi shanka ho to hamare Expert se bhi pooch sakte hain.',
        style: TextStyle(fontSize: 12, height: 1.5, color: Color(Brand.muted)),
      ),
      const SizedBox(height: 12),
      _guidanceBox(),
    ]);
  }

  Widget _tabSimilar(Tender t) {
    if (_similar.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Isi category ke dusre tender yahan dikhenge. Thoda intezaar kijiye ya Explore me dekhiye.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(Brand.secondary), height: 1.5),
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        for (final s in _similar)
          TenderCard(
            tender: s,
            onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => TenderDetailsScreen(tender: s))),
          ),
      ],
    );
  }

  /// Neeche sthayi action bar — Save / My Bids / Portal (v2 design).
  Widget _bottomBar(Tender t) {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.fromLTRB(
          16, 10, 16, 10 + MediaQuery.of(context).padding.bottom),
      child: Row(
        children: [
          AnimatedBuilder(
            animation: bookmarks,
            builder: (_, __) => OutlinedButton(
              onPressed: _toggleSave,
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(Brand.royal),
                side: const BorderSide(color: Color(Brand.royal)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(Brand.buttonRadius)),
              ),
              child: Text(bookmarks.contains(t.id) ? 'Saved' : 'Save',
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 15)),
            ),
          ),
          const SizedBox(width: 10),
          AnimatedBuilder(
            animation: myBids,
            builder: (_, __) {
              final inBids = myBids.contains(t.id);
              return OutlinedButton(
                onPressed: () async {
                  if (!await requireLogin(context)) return;
                  if (inBids) {
                    await myBids.remove(t.id);
                    _snack('My Bids se hataya gaya');
                  } else {
                    await myBids.add(t);
                    _snack('My Bids me joda gaya');
                  }
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(Brand.royal),
                  side: const BorderSide(color: Color(Brand.royal)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                  shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(Brand.buttonRadius)),
                ),
                child: Text(inBids ? 'My Bids ✓' : 'My Bids',
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 15)),
              );
            },
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ElevatedButton(
              onPressed: _openPortal,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(Brand.royal),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(Brand.buttonRadius)),
              ),
              child: const Text('Portal Par Kholo',
                  style:
                      TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
            ),
          ),
        ],
      ),
    );
  }

  /// Tender ka saral sankshep — uplabdh jaankari se bana hua
  Widget _summaryBox(Tender t) {
    final bits = <String>[];
    bits.add(
        '${t.org ?? 'Ek sarkari vibhaag'} dwara ${t.sectorLabel} kshetra ka tender nikala gaya hai.');
    if (t.place.isNotEmpty) bits.add('Sthan: ${t.place}.');
    if (t.valueInr != null) {
      bits.add('Anumaanit value ${fmtInrFull(t.valueInr)} hai.');
    }
    if (t.emdInr != null && t.emdInr! > 0) {
      bits.add('EMD ${fmtInrFull(t.emdInr)} lagegi.');
    }
    if (t.closingAt != null) {
      bits.add(
          'Bid jama karne ki aakhiri tithi ${fmtDate(t.closingAt)} hai (${daysText(t.daysLeft).toLowerCase()}).');
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: const Color(Brand.tint),
          borderRadius: BorderRadius.circular(Brand.cardRadius)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Sankshep',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(Brand.navy))),
          const SizedBox(height: 6),
          Text(bits.join(' '),
              style: const TextStyle(
                  fontSize: 13,
                  height: 1.55,
                  color: Color(Brand.secondary))),
        ],
      ),
    );
  }

  /// AI Se Samjhiye — paid plan par AI is tender ko saral Hindi me samjhata hai.
  Widget _aiBox() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(Brand.cardRadius),
          border: Border.all(color: const Color(Brand.border))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(PhosphorIconsRegular.sparkle,
                size: 20, color: Color(Brand.royal)),
            const SizedBox(width: 8),
            const Expanded(
              child: Text('AI Se Samjhiye',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(Brand.navy))),
            ),
            if (_aiLoading)
              const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Color(Brand.royal)))
            else
              OutlinedButton(
                onPressed: _aiExplain,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(Brand.royal),
                  side: const BorderSide(color: Color(Brand.royal)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(Brand.buttonRadius)),
                ),
                child: Text(
                    session.isPaid
                        ? (_aiText == null ? 'Samjhaiye' : 'Dobara')
                        : 'Paid Plan Me',
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 13)),
              ),
          ]),
          if (_aiText != null) ...[
            const SizedBox(height: 10),
            Text(_aiText!,
                style: const TextStyle(
                    fontSize: 13,
                    height: 1.6,
                    color: Color(Brand.secondary))),
          ] else if (!session.isPaid) ...[
            const SizedBox(height: 6),
            const Text(
              'AI is tender ko saral Hindi me samjhata hai — kaam kya hai, kaun bid kar sakta hai, kya dhyaan rahe. Ye suvidha paid plan me hai.',
              style: TextStyle(
                  fontSize: 12, height: 1.5, color: Color(Brand.muted)),
            ),
          ],
        ],
      ),
    );
  }

  /// Is tender par guidance ka pravesh — Expert Chat.
  Widget _guidanceBox() {
    return InkWell(
      onTap: () async {
        final nav = Navigator.of(context);
        if (!await requireLogin(context)) return;
        nav.push(MaterialPageRoute(builder: (_) => const ChatScreen()));
      },
      borderRadius: BorderRadius.circular(Brand.cardRadius),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: const Color(Brand.tint),
            borderRadius: BorderRadius.circular(Brand.cardRadius)),
        child: const Row(
          children: [
            Icon(PhosphorIconsRegular.headset,
                size: 24, color: Color(Brand.royal)),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Is Tender Par Guidance Chahiye?',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(Brand.navy))),
                  SizedBox(height: 2),
                  Text(
                    'Eligibility, documents ya filing — expert se baat kijiye.',
                    style: TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: Color(Brand.secondary)),
                  ),
                ],
              ),
            ),
            Icon(PhosphorIconsRegular.caretRight,
                size: 18, color: Color(Brand.royal)),
          ],
        ),
      ),
    );
  }

  /// Profile ke hisaab se match — sector/rajya profile me hai ya nahi
  Widget _eligibilityBox(Tender t) {
    return AnimatedBuilder(
      animation: session,
      builder: (_, __) {
        if (!session.isLoggedIn) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(Brand.cardRadius),
                border: Border.all(color: const Color(Brand.border))),
            child: Row(
              children: [
                const Icon(PhosphorIconsRegular.target,
                    size: 22, color: Color(Brand.royal)),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Login karke business profile banaiye — phir har tender par dikhega ki woh aapke liye match hai ya nahi.',
                    style: TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        color: Color(Brand.secondary)),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const LoginScreen())),
                  child: const Text('Login'),
                ),
              ],
            ),
          );
        }
        final u = session.user!;
        final checks = <(bool?, String)>[
          (
            u.sectors.isEmpty ? null : u.sectors.contains(t.sector),
            'Category: ${t.sectorLabel}'
          ),
          (
            u.state.isEmpty ? null : (t.state != null && u.state == t.state),
            'Rajya: ${t.state ?? '—'} (aapka: ${u.state.isEmpty ? 'set nahi' : u.state})'
          ),
        ];
        final matched = checks.where((c) => c.$1 == true).length;
        final known = checks.where((c) => c.$1 != null).length;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(Brand.cardRadius),
              border: Border.all(color: const Color(Brand.border))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Icon(PhosphorIconsRegular.target,
                    size: 19, color: Color(Brand.royal)),
                const SizedBox(width: 8),
                const Text('Patrata — Profile Se Match',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(Brand.navy))),
                const Spacer(),
                if (known > 0)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                        color: matched == known
                            ? const Color(0xFFDCF5F0)
                            : const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(999)),
                    child: Text('$matched/$known match',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: matched == known
                                ? const Color(Brand.teal)
                                : const Color(0xFF92400E))),
                  ),
              ]),
              const SizedBox(height: 10),
              ...checks.map((c) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(children: [
                      Icon(
                        c.$1 == true
                            ? PhosphorIconsFill.checkCircle
                            : c.$1 == false
                                ? PhosphorIconsFill.xCircle
                                : PhosphorIconsRegular.minusCircle,
                        size: 16,
                        color: c.$1 == true
                            ? const Color(Brand.teal)
                            : c.$1 == false
                                ? const Color(Brand.danger)
                                : const Color(Brand.muted),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                          child: Text(c.$2,
                              style: const TextStyle(
                                  fontSize: 13, color: Color(Brand.navy)))),
                    ]),
                  )),
              if (u.sectors.isEmpty || u.state.isEmpty)
                TextButton(
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const BusinessProfileScreen())),
                  child: const Text('Profile poora kijiye →',
                      style: TextStyle(fontSize: 13)),
                ),
              const Text(
                'Note: Ye sirf profile ke hisaab se sanket hai. Asli yogyata tender document me di shartein tay karti hain.',
                style: TextStyle(fontSize: 12, color: Color(Brand.muted)),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _row(String label, String value,
      {bool bold = false, bool last = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(
                bottom: BorderSide(color: Color(Brand.border))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label,
                style: const TextStyle(
                    fontSize: 12, color: Color(Brand.muted))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(value,
                textAlign: TextAlign.right,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                    color: const Color(Brand.navy))),
          ),
        ],
      ),
    );
  }
}
