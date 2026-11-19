import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../bids.dart';
import '../bookmarks.dart';
import '../models.dart';
import '../session.dart';
import '../utils.dart';
import '../widgets.dart';
import 'alerts.dart';
import 'business_profile.dart';
import 'calendar.dart';
import 'login.dart';
import 'plans.dart';
import 'support.dart';
import 'vault.dart';

class ProfileScreen extends StatelessWidget {
  final void Function(Tender) onOpenTender;
  const ProfileScreen({super.key, required this.onOpenTender});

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
      body: AnimatedBuilder(
        animation: Listenable.merge([session, bookmarks, myBids]),
        builder: (_, __) {
          final u = session.user;
          final loggedIn = session.isLoggedIn;
          return ListView(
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              loggedIn ? u!.displayName : 'Guest User',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text(
                            loggedIn
                                ? '+91 ${u!.number} • ${u.plan == 'free' ? 'Free Plan' : u.plan}'
                                : 'Free Plan • Login karke profile banaiye',
                            style: const TextStyle(
                                color: Color(0xFFB9C4DC), fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                    if (!loggedIn)
                      OutlinedButton(
                        onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const LoginScreen())),
                        style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Color(0xFF4A5B85))),
                        child: const Text('Login'),
                      )
                    else
                      OutlinedButton(
                        onPressed: () async {
                          await session.logout();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('Logout ho gaya.')));
                          }
                        },
                        style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Color(0xFF4A5B85))),
                        child: const Text('Logout'),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _menuCard([
                _item(context, PhosphorIconsRegular.buildings,
                    'Business Profile',
                    loggedIn
                        ? 'Firm, GSTIN, PAN aur ruchi ke kshetra'
                        : 'Login karke firm ki jaankari jodiye', () {
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const BusinessProfileScreen()));
                }),
                _item(context, PhosphorIconsRegular.crown,
                    'Plans & Subscription', 'Free / Professional / Business',
                    () {
                  Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const PlansScreen()));
                }),
                _item(context, PhosphorIconsRegular.bellRinging, 'My Alerts',
                    'Apni category ke tender ki suchna', () async {
                  if (!await requireLogin(context)) return;
                  if (!context.mounted) return;
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              AlertsScreen(onOpenTender: onOpenTender)));
                }),
                _item(context, PhosphorIconsRegular.headset, 'Expert Support',
                    'Tender bharne, GeM aur documentation me madad', () async {
                  if (!await requireLogin(context)) return;
                  if (!context.mounted) return;
                  Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const SupportScreen()));
                }),
              ]),
              const SizedBox(height: 12),
              _menuCard([
                _item(context, PhosphorIconsRegular.folderOpen,
                    'Document Vault', 'Bid ke kagazon ki checklist', () async {
                  if (!await requireLogin(context)) return;
                  if (!context.mounted) return;
                  Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const VaultScreen()));
                }),
                _item(context, PhosphorIconsRegular.calendarBlank,
                    'Tender Calendar', 'Band hone ki tithi ke hisaab se tender',
                    () async {
                  if (!await requireLogin(context)) return;
                  if (!context.mounted) return;
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              CalendarScreen(onOpenTender: onOpenTender)));
                }),
                _item(context, PhosphorIconsRegular.info, 'BidMitra ke baare me',
                    'Your Partner from Bid to Win', () {
                  showAboutDialog(
                    context: context,
                    applicationName: 'BidMitra',
                    applicationVersion: '1.2.2',
                    applicationLegalese:
                        'BidMitra — Find. Bid. Win.\nPoore India ke live sarkari tender, ek hi jagah. Data sarkari portalon se khud jama kiya jata hai.',
                  );
                }),
              ]),
              const SizedBox(height: 16),
              Text(
                'Is phone par ${bookmarks.all.length} tender save hain • ${myBids.count} bids track ho rahi hain • App version 1.2.2',
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 11.5, color: Color(0xFF8A90A6)),
              ),
            ],
          );
        },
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
