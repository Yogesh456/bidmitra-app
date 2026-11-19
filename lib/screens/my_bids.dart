import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../utils.dart';

class MyBidsScreen extends StatelessWidget {
  const MyBidsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const steps = [
      'Shortlisted',
      'Documents Taiyaar',
      'Bid Jama (Submitted)',
      'Technical Evaluation',
      'Financial Evaluation',
      'Awarded / Lost',
    ];
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: AppBar(
        backgroundColor: const Color(Brand.navy),
        foregroundColor: Colors.white,
        title: const Text('My Bids',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE3E6EF))),
            child: const Column(
              children: [
                Icon(PhosphorIconsRegular.briefcase,
                    size: 42, color: Color(Brand.royal)),
                SizedBox(height: 12),
                Text('Bid Management jald aa raha hai',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: Color(Brand.navy))),
                SizedBox(height: 8),
                Text(
                  'Yahan aap har tender ko bid banne tak track kar payenge — kis stage par hai, kaun se document bache hain, aur result kya aaya.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 13, height: 1.55, color: Color(0xFF555A6E)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text('Bid Pipeline aisi dikhegi:',
              style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: Color(Brand.navy))),
          const SizedBox(height: 10),
          ...steps.asMap().entries.map((e) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE3E6EF))),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 13,
                      backgroundColor: const Color(0xFFEEF2FF),
                      child: Text('${e.key + 1}',
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(Brand.royal))),
                    ),
                    const SizedBox(width: 12),
                    Text(e.value,
                        style: const TextStyle(
                            fontSize: 13.5, color: Color(Brand.navy))),
                  ],
                ),
              )),
          const SizedBox(height: 8),
          const Text(
            'Tab tak: jo tender pasand aaye use bookmark se Save kar lijiye — Saved tab me sab milenge.',
            style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B), height: 1.5),
          ),
        ],
      ),
    );
  }
}
