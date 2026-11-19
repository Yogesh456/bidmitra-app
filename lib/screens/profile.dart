import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../utils.dart';
import '../bookmarks.dart';
import 'login.dart';
import 'plans.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: AppBar(
        backgroundColor: const Color(Brand.navy),
        foregroundColor: Colors.white,
        title: const Text('Profile',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: const Color(Brand.navy),
                borderRadius: BorderRadius.circular(14)),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 26,
                  backgroundColor: Color(0xFF22345E),
                  child: Icon(PhosphorIconsRegular.userCircle,
                      size: 30, color: Colors.white),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Guest User',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800)),
                      SizedBox(height: 2),
                      Text('Free Plan • Login jald aa raha hai',
                          style: TextStyle(
                              color: Color(0xFFB9C4DC), fontSize: 12.5)),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const LoginScreen())),
                  style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFF4A5B85))),
                  child: const Text('Login'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _menuCard([
            _item(context, PhosphorIconsRegular.crown, 'Plans & Subscription',
                'Free / Professional / Business', () {
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const PlansScreen()));
            }),
            _item(context, PhosphorIconsRegular.bookmarkSimple, 'Saved Tenders',
                'Bookmark kiye hue tender (neeche Saved tab me bhi)', () {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Saved tender neeche "Saved" tab me milenge.')));
            }),
            _item(context, PhosphorIconsRegular.headset, 'Expert Support',
                'Tender bharne me madad — jald aa raha hai', () {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text(
                      'Expert support seva jald shuru hogi — GeM, DSC, documentation madad ke saath.')));
            }),
          ]),
          const SizedBox(height: 12),
          _menuCard([
            _item(context, PhosphorIconsRegular.info, 'BidMitra ke baare me',
                'Your Partner from Bid to Win', () {
              showAboutDialog(
                context: context,
                applicationName: 'BidMitra',
                applicationVersion: '1.0.1',
                applicationLegalese:
                    'BidMitra — Find. Bid. Win.\nPoore India ke live sarkari tender, ek hi jagah. Data sarkari portalon se khud jama kiya jata hai.',
              );
            }),
          ]),
          const SizedBox(height: 16),
          AnimatedBuilder(
            animation: bookmarks,
            builder: (_, __) => Text(
              'Is phone par ${bookmarks.all.length} tender save hain • App version 1.0.1',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11.5, color: Color(0xFF8A90A6)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _menuCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE3E6EF))),
      child: Column(children: children),
    );
  }

  Widget _item(BuildContext context, IconData icon, String title,
      String subtitle, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: const Color(Brand.royal), size: 23),
      title: Text(title,
          style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: Color(Brand.navy))),
      subtitle: Text(subtitle,
          style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
      trailing: const Icon(PhosphorIconsRegular.caretRight,
          size: 16, color: Color(0xFF94A3B8)),
      onTap: onTap,
    );
  }
}
