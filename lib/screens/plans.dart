import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../api.dart';
import '../session.dart';
import '../utils.dart';
import 'login.dart';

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
        padding: const EdgeInsets.all(14),
        children: [
          const Text(
            'Launch offer: abhi sab live tender sabke liye muft hain. Paid plan chahiye to request bhejiye — hamari team WhatsApp par sampark karke activation kar degi. Online payment jald aa raha hai.',
            style:
                TextStyle(fontSize: 13, height: 1.5, color: Color(0xFF555A6E)),
          ),
          const SizedBox(height: 12),
          ..._plans.map((p) => _planCard(context, p)),
          const SizedBox(height: 6),
          const Text(
            'Expert madad chahiye? Tender bharne, GeM registration aur documentation ki seva Home → Expert Madad se milti hai.',
            style:
                TextStyle(fontSize: 12.5, height: 1.5, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }

  Widget _planCard(BuildContext context, _Plan p) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: p.recommended
                ? const Color(Brand.royal)
                : const Color(0xFFE3E6EF),
            width: p.recommended ? 2 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(p.name,
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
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
                          fontSize: 11,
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
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: Color(Brand.navy))),
              Padding(
                padding: const EdgeInsets.only(bottom: 4, left: 4),
                child: Text('/ ${p.period}',
                    style: const TextStyle(
                        fontSize: 12.5, color: Color(0xFF64748B))),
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
                                fontSize: 13.5, color: Color(0xFF333A4D)))),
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
                    : const Color(0xFFEEF2FF),
                foregroundColor:
                    p.recommended ? Colors.white : const Color(Brand.royal),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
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
