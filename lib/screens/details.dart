import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../api.dart';
import '../bids.dart';
import '../models.dart';
import '../session.dart';
import '../utils.dart';
import '../widgets.dart';
import '../bookmarks.dart';
import 'business_profile.dart';
import 'login.dart';
import 'plans.dart';

class TenderDetailsScreen extends StatefulWidget {
  final Tender tender;
  const TenderDetailsScreen({super.key, required this.tender});

  @override
  State<TenderDetailsScreen> createState() => _TenderDetailsScreenState();
}

class _TenderDetailsScreenState extends State<TenderDetailsScreen> {
  late Tender _t;
  bool _refreshing = true;

  @override
  void initState() {
    super.initState();
    _t = widget.tender;
    _refresh();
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

  /// Band tender ka roop — sirf naam khula, baaki dhundhla + login/plan ka raasta.
  Widget _lockedScaffold(Tender t) {
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: AppBar(
        backgroundColor: const Color(Brand.navy),
        foregroundColor: Colors.white,
        title: const Text('Tender Details',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE3E6EF))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.title,
                    style: const TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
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
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFBFDBFE))),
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
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: Color(Brand.navy))),
                    ]),
                    const SizedBox(height: 8),
                    Text(
                      guest
                          ? 'Is tender ki poori jaankari — value, EMD, band hone ki tithi, vibhaag aur portal link — dekhne ke liye pehle login kijiye. Paid plan lene par saari details khul jayengi.'
                          : 'Aapke Free plan me sirf tender ka naam dikhta hai. Poori jaankari — value, EMD, tithiyan aur portal link — ke liye koi paid plan lijiye.',
                      style: const TextStyle(
                          fontSize: 13, height: 1.55, color: Color(0xFF1E3A5F)),
                    ),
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
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10))),
                        child: Text(guest ? 'Login Kijiye' : 'Plans Dekhiye',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 14.5)),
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
      appBar: AppBar(
        backgroundColor: const Color(Brand.navy),
        foregroundColor: Colors.white,
        title: const Text('Tender Details',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
        actions: [
          AnimatedBuilder(
            animation: bookmarks,
            builder: (_, __) => IconButton(
              icon: Icon(bookmarks.contains(t.id)
                  ? PhosphorIconsFill.bookmarkSimple
                  : PhosphorIconsRegular.bookmarkSimple),
              onPressed: () async {
                if (!await requireLogin(context)) return;
                await bookmarks.toggle(t);
                _snack(bookmarks.contains(t.id)
                    ? 'Tender save ho gaya'
                    : 'Tender saved se hataya gaya');
              },
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE3E6EF))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.title,
                    style: const TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        color: Color(Brand.navy),
                        height: 1.35)),
                const SizedBox(height: 6),
                if (t.org != null)
                  Text(t.org!,
                      style: const TextStyle(
                          fontSize: 13.5, color: Color(0xFF555A6E))),
                if (t.place.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Row(children: [
                      const Icon(PhosphorIconsRegular.mapPin,
                          size: 14, color: Color(0xFF64748B)),
                      const SizedBox(width: 4),
                      Text(t.place,
                          style: const TextStyle(
                              fontSize: 13, color: Color(0xFF555A6E))),
                    ]),
                  ),
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                      color: Color(daysColor(t.daysLeft)).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(PhosphorIconsRegular.clock,
                          size: 17, color: Color(daysColor(t.daysLeft))),
                      const SizedBox(width: 7),
                      Text(daysText(t.daysLeft),
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: Color(daysColor(t.daysLeft)))),
                    ],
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
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE3E6EF))),
            child: Column(
              children: [
                _row('Tender Value (anumaanit)', fmtInrFull(t.valueInr),
                    bold: true),
                _row('EMD', fmtInrFull(t.emdInr)),
                _row('Prakashit (Published)', fmtDate(t.publishedAt)),
                _row('Band Hone Ki Tithi (Closing)', fmtDate(t.closingAt),
                    bold: true),
                _row('Category', t.sectorLabel),
                _row('Rajya', t.state ?? '—'),
                _row('Jila', t.district ?? '—'),
                _row('Ref No.', t.refNo ?? '—'),
                _row('Portal', t.portalName, last: true),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _summaryBox(t),
          const SizedBox(height: 12),
          _eligibilityBox(t),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFBFDBFE))),
            child: const Text(
              'Poori jaankari, documents aur bid jama karne ke liye sarkari portal par jaiye. BidMitra sirf tender ki jaankari deta hai — bid hamesha aadhikarik portal par hi bhari jati hai.',
              style: TextStyle(fontSize: 12.5, height: 1.5, color: Color(0xFF1E3A5F)),
            ),
          ),
          const SizedBox(height: 16),
          AnimatedBuilder(
            animation: myBids,
            builder: (_, __) {
              final inBids = myBids.contains(t.id);
              return OutlinedButton.icon(
                onPressed: () async {
                  if (!await requireLogin(context)) return;
                  if (inBids) {
                    await myBids.remove(t.id);
                    _snack('My Bids se hataya gaya');
                  } else {
                    await myBids.add(t);
                    _snack('My Bids me joda gaya — neeche My Bids tab me stage badal sakte hain');
                  }
                },
                icon: Icon(
                    inBids
                        ? PhosphorIconsFill.briefcase
                        : PhosphorIconsRegular.briefcase,
                    size: 19),
                label: Text(inBids ? 'My Bids Me Hai ✓' : 'My Bids Me Jodiye',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14.5)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(Brand.royal),
                  side: const BorderSide(color: Color(Brand.royal)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          ElevatedButton.icon(
            onPressed: _openPortal,
            icon: const Icon(PhosphorIconsRegular.arrowSquareOut, size: 19),
            label: const Text('Sarkari Portal Par Dekhiye',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(Brand.teal),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
          if (_refreshing)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Center(
                  child: Text('Taaza jaankari laayi ja rahi hai…',
                      style:
                          TextStyle(fontSize: 11.5, color: Color(0xFF8A90A6)))),
            ),
          const SizedBox(height: 20),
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: const Color(0xFFF0FDF9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFA7F3EA))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(children: [
            Icon(PhosphorIconsRegular.sparkle,
                size: 17, color: Color(Brand.teal)),
            SizedBox(width: 6),
            Text('Sankshep Me',
                style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: Color(Brand.navy))),
          ]),
          const SizedBox(height: 6),
          Text(bits.join(' '),
              style: const TextStyle(
                  fontSize: 13, height: 1.55, color: Color(0xFF134E4A))),
        ],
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
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE3E6EF))),
            child: Row(
              children: [
                const Icon(PhosphorIconsRegular.target,
                    size: 22, color: Color(Brand.royal)),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Login karke business profile banaiye — phir har tender par dikhega ki woh aapke liye match hai ya nahi.',
                    style: TextStyle(fontSize: 12.5, height: 1.45),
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
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE3E6EF))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Icon(PhosphorIconsRegular.target,
                    size: 19, color: Color(Brand.royal)),
                const SizedBox(width: 7),
                const Text('Aapke Profile Se Match',
                    style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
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
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: matched == known
                                ? const Color(0xFF0F766E)
                                : const Color(0xFF92400E))),
                  ),
              ]),
              const SizedBox(height: 8),
              ...checks.map((c) => Padding(
                    padding: const EdgeInsets.only(bottom: 5),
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
                                ? const Color(0xFFDC2626)
                                : const Color(0xFF94A3B8),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                          child: Text(c.$2,
                              style: const TextStyle(fontSize: 12.5))),
                    ]),
                  )),
              if (u.sectors.isEmpty || u.state.isEmpty)
                TextButton(
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const BusinessProfileScreen())),
                  child: const Text('Profile poora kijiye →',
                      style: TextStyle(fontSize: 12.5)),
                ),
              const Text(
                'Note: Ye sirf profile ke hisaab se sanket hai. Asli yogyata tender document me di shartein tay karti hain.',
                style: TextStyle(fontSize: 11, color: Color(0xFF8A90A6)),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _row(String label, String value, {bool bold = false, bool last = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: Color(0xFFEDF0F6))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 138,
            child: Text(label,
                style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B))),
          ),
          Expanded(
            child: Text(value,
                style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                    color: const Color(Brand.navy))),
          ),
        ],
      ),
    );
  }
}
