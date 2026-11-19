import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../api.dart';
import '../session.dart';
import '../utils.dart';
import '../widgets.dart';
import 'chat.dart';

/// Expert Support — BidMitra ki sahayata sevayein (blueprint ke rate).
/// Request WhatsApp par jaati hai; login ho to server par bhi darj hoti hai.
class SupportService {
  final String name;
  final String desc;
  final int price;
  const SupportService(this.name, this.desc, this.price);
}

const supportServices = [
  SupportService('Expert Guidance', 'Expert se baat karke sahi disha — kaun sa tender bharein, kaise bharein, kya kagaz lagega', 299),
  SupportService('Eligibility Check', 'Tender ke liye aapki yogyata ki poori jaanch', 299),
  SupportService('Document Analysis', 'Tender documents padhkar saral bhasha me samjhaya jayega', 499),
  SupportService('Documentation Taiyaari', 'Bid ke saare kagaz taiyaar karne me madad', 999),
  SupportService('GeM Registration', 'GeM portal par firm ka registration', 999),
  SupportService('GeM Product Listing', 'GeM par product/service listing', 499),
  SupportService('Digital Signature (DSC)', 'Tender bharne ke liye Class-3 DSC banwane me poori madad', 499),
  SupportService('Business Registration', 'GST / Udyam registration aur firm ke kagaz taiyaar karwana', 499),
  SupportService('Technical Bid Taiyaari', 'Technical bid ka poora dastavej taiyaar', 1499),
  SupportService('Financial Bid Taiyaari', 'Rate aur financial bid ki taiyaari', 999),
  SupportService('GeM Complete Bid', 'GeM tender ki poori bid, shuru se ant tak', 1999),
  SupportService('Sarkari Tender Complete', 'Kisi bhi sarkari portal ki poori bid seva', 2999),
];

const _whatsAppNumber = '917089141202'; // BidMitra / Vinayak Graphics

/// Seva ki request — server par darj + WhatsApp par baat shuru.
/// Support screen aur Plans (Filing Support) dono yahi istemal karte hain.
Future<void> requestSupportService(
    BuildContext context, SupportService s) async {
  // Server par darj (login ho to number ke saath, warna bina)
  try {
    await postAppRequest(session.token,
        type: 'support',
        item: s.name,
        note: 'Rate ₹${s.price} — app se request');
  } catch (_) {}
  final who = session.isLoggedIn ? 'Mera number: ${session.user!.number}. ' : '';
  final msg = Uri.encodeComponent(
      'Namaste BidMitra, mujhe "${s.name}" seva chahiye (₹${s.price}). ${who}Kripya details batayein.');
  final uri = Uri.parse('https://wa.me/$_whatsAppNumber?text=$msg');
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('WhatsApp khul nahi paya — hamara number: +91 70891 41202')));
    }
  }
}

class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: AppBar(
        backgroundColor: const Color(Brand.navy),
        foregroundColor: Colors.white,
        title: const Text('Expert Support',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: const Color(Brand.tint),
                borderRadius: BorderRadius.circular(Brand.cardRadius)),
            child: const Text(
              'Tender bharna mushkil lag raha hai? Hamari team har kadam par saath hai — guidance, documentation aur bid jama karne tak. Kisi seva par "Request Kijiye" dabaiye, WhatsApp par baat shuru ho jayegi.',
              style: TextStyle(
                  fontSize: 13, height: 1.5, color: Color(Brand.navy)),
            ),
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: () async {
              final nav = Navigator.of(context);
              if (!await requireLogin(context)) return;
              nav.push(
                  MaterialPageRoute(builder: (_) => const ChatScreen()));
            },
            borderRadius: BorderRadius.circular(Brand.cardRadius),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(Brand.cardRadius),
                  border: Border.all(color: const Color(Brand.border))),
              child: const Row(
                children: [
                  Icon(PhosphorIconsRegular.chatCircleDots,
                      size: 24, color: Color(Brand.royal)),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Expert Se Baat Kijiye — Chat',
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Color(Brand.navy))),
                        SizedBox(height: 2),
                        Text('Sawaal app ke andar hi poochhiye, jawab yahin milega.',
                            style: TextStyle(
                                fontSize: 12, color: Color(Brand.muted))),
                      ],
                    ),
                  ),
                  Icon(PhosphorIconsRegular.caretRight,
                      size: 18, color: Color(Brand.muted)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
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
                    const Icon(PhosphorIconsRegular.headset,
                        size: 22, color: Color(Brand.royal)),
                    const SizedBox(width: 12),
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
          const SizedBox(height: 8),
          const Text(
            'Note: Ye sevayein BidMitra team dwara di jati hain. Bid hamesha aadhikarik sarkari portal par hi jama hoti hai.',
            style: TextStyle(fontSize: 12, color: Color(Brand.muted)),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
