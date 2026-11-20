import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../api.dart';
import '../session.dart';
import '../utils.dart';
import 'login.dart';
import 'support.dart';

class _Plan {
  final String name;
  final String price;
  final String period;
  final List<String> features;
  final bool recommended;
  const _Plan(this.name, this.price, this.period, this.features,
      {this.recommended = false});
}

const _plans = [
  _Plan('Free', '₹0', 'hamesha', [
    'Tender khoj aur basic details',
    '10 tender tak save',
    'Roz ke naye tender (app me)',
  ]),
  _Plan('Professional', '₹499', 'mahina', [
    'Bina seema tender aur details',
    'Poora India coverage',
    'Documents download (portal se)',
    'Turant alerts — push + email',
    'Advanced filters',
  ], recommended: true),
  _Plan('Business', '₹999', 'mahina', [
    'Professional ki sab suvidha',
    'AI tender analysis',
    'Eligibility matching',
    'Bid management + document vault',
    'Priority expert support',
  ]),
];

class PlansScreen extends StatelessWidget {
  const PlansScreen({super.key});

  Future<void> _subscribe(BuildContext context, _Plan p) async {
    if (!session.isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Plan request ke liye pehle login kijiye.')));
      await Navigator.push(context,
          MaterialPageRoute(builder: (_) => const LoginScreen()));
      if (!session.isLoggedIn || !context.mounted) return;
    }
    try {
      await postAppRequest(session.token,
          type: 'plan',
          item: p.name,
          note: '${p.price}/${p.period} — app se request');
    } catch (_) {}
    final msg = Uri.encodeComponent(
        'Namaste BidMitra, mujhe "${p.name}" plan (${p.price}/${p.period}) lena hai. Mera number: ${session.user!.number}. Kripya activation ki jaankari dijiye.');
    final uri = Uri.parse('https://wa.me/917089141202?text=$msg');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Request darj ho gayi hai. WhatsApp number: +91 70891 41202')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: AppBar(
        backgroundColor: const Color(Brand.navy),
        foregroundColor: Colors.white,
        title: const Text('Plans',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Paid plan chahiye to request bhejiye — hamari team WhatsApp par sampark karke activation kar degi. Online payment jald aa raha hai.',
            style:
                TextStyle(fontSize: 13, height: 1.5, color: Color(Brand.secondary)),
          ),
          const SizedBox(height: 14),
          ..._plans.map((p) => _planCard(context, p)),
          const SizedBox(height: 10),
          _compareTable(),
          const SizedBox(height: 16),
          _filingSupport(context),
        ],
      ),
    );
  }

  /// Filing Support — BidMitra sirf tender ki jaankari nahi deta;
  /// guidance, documentation aur poori bid filing me bhi saath deta hai.
  /// (User ka order 2026-11-19: pricing me Filing Support lazmi ho.)
  Widget _filingSupport(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Filing Support',
            style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Color(Brand.navy))),
        const SizedBox(height: 4),
        const Text(
          'Sirf jaankari nahi — expert team aapke saath tender bharti bhi hai: guidance, documentation aur poori bid taiyaari.',
          style: TextStyle(
              fontSize: 13, height: 1.5, color: Color(Brand.secondary)),
        ),
        const SizedBox(height: 12),
        ...supportServices.map((s) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(Brand.cardRadius),
                  border: Border.all(color: const Color(Brand.border))),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.name,
                            style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Color(Brand.navy))),
                        const SizedBox(height: 2),
                        Text(s.desc,
                            style: const TextStyle(
                                fontSize: 12, color: Color(Brand.muted))),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(fmtInrFull(s.price),
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Color(Brand.navy))),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: () => requestSupportService(context, s),
                        borderRadius:
                            BorderRadius.circular(Brand.buttonRadius),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                              color: const Color(Brand.royal),
                              borderRadius: BorderRadius.circular(
                                  Brand.buttonRadius)),
                          child: const Text('Request Kijiye',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            )),
        const SizedBox(height: 4),
        const Text(
          'Sawaal hai? Home screen se Expert Chat me expert se seedha baat kijiye.',
          style: TextStyle(
              fontSize: 12, height: 1.5, color: Color(Brand.muted)),
        ),
      ],
    );
  }

  /// Free vs Paid — saaf antar (user ko bina ghumaye samajh aaye ki
  /// paid me asal me kya khulta hai).
  Widget _compareTable() {
    const rows = <(String, bool, bool)>[
      ('Tender khojna aur naam dekhna', true, true),
      ('Tender save karna', true, true),
      ('Poori details — value, EMD, tithiyan', false, true),
      ('Portal link aur tender documents', false, true),
      ('AI Tender Assistant (saral Hindi me)', false, true),
      ('Expert Chat aur guidance', true, true),
      ('Bid Workspace aur Document Vault', true, true),
    ];
    Widget mark(bool v) => Icon(
        v ? PhosphorIconsFill.checkCircle : PhosphorIconsRegular.minusCircle,
        size: 19,
        color: v ? const Color(Brand.teal) : const Color(Brand.muted));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Free vs Paid — Saaf Antar',
            style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Color(Brand.navy))),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(Brand.cardRadius),
              border: Border.all(color: const Color(Brand.border))),
          child: Column(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: const BoxDecoration(
                    color: Color(Brand.tint),
                    borderRadius: BorderRadius.vertical(
                        top: Radius.circular(Brand.cardRadius))),
                child: const Row(
                  children: [
                    Expanded(
                        child: Text('Suvidha',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(Brand.navy)))),
                    SizedBox(
                        width: 52,
                        child: Text('Free',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(Brand.navy)))),
                    SizedBox(
                        width: 52,
                        child: Text('Paid',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(Brand.royal)))),
                  ],
                ),
              ),
              ...rows.map((r) => Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: const BoxDecoration(
                        border: Border(
                            top: BorderSide(color: Color(Brand.border)))),
                    child: Row(
                      children: [
                        Expanded(
                            child: Text(r.$1,
                                style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(Brand.navy)))),
                        SizedBox(width: 52, child: Center(child: mark(r.$2))),
                        SizedBox(width: 52, child: Center(child: mark(r.$3))),
                      ],
                    ),
                  )),
            ],
          ),
        ),
      ],
    );
  }

  Widget _planCard(BuildContext context, _Plan p) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(Brand.cardRadius),
        border: Border.all(
            color: p.recommended
                ? const Color(Brand.royal)
                : const Color(Brand.border),
            width: p.recommended ? 2 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(p.name,
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(Brand.navy))),
              const Spacer(),
              if (p.recommended)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                      color: const Color(Brand.royal),
                      borderRadius: BorderRadius.circular(999)),
                  child: const Text('Recommended',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(p.price,
                  style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Color(Brand.navy))),
              Padding(
                padding: const EdgeInsets.only(bottom: 4, left: 4),
                child: Text('/ ${p.period}',
                    style: const TextStyle(
                        fontSize: 12, color: Color(Brand.muted))),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...p.features.map((f) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(PhosphorIconsFill.checkCircle,
                        size: 17, color: Color(Brand.teal)),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text(f,
                            style: const TextStyle(
                                fontSize: 13, color: Color(Brand.navy)))),
                  ],
                ),
              )),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed:
                  p.name == 'Free' ? null : () => _subscribe(context, p),
              style: ElevatedButton.styleFrom(
                backgroundColor: p.recommended
                    ? const Color(Brand.royal)
                    : const Color(Brand.tint),
                foregroundColor:
                    p.recommended ? Colors.white : const Color(Brand.royal),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(Brand.buttonRadius)),
              ),
              child: Text(
                  p.name == 'Free'
                      ? 'Abhi Yahi Plan Hai'
                      : 'Request Bhejiye — WhatsApp Par',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}
