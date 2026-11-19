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
import 'chat.dart';
import 'login.dart';
import 'market.dart';
import 'my_bids.dart';
import 'plans.dart';
import 'requests.dart';
import 'saved.dart';
import 'support.dart';
import 'vault.dart';

class ProfileScreen extends StatelessWidget {
  final void Function(Tender) onOpenTender;
  const ProfileScreen({super.key, required this.onOpenTender});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      body: AnimatedBuilder(
        animation: Listenable.merge([session, bookmarks, myBids]),
        builder: (_, __) {
          final u = session.user;
          final loggedIn = session.isLoggedIn;
          return ListView(
            padding: EdgeInsets.zero,
            children: [
              _header(context, loggedIn, u),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _menuCard([
                      _item(context, PhosphorIconsRegular.buildings,
                          'Business Profile', () {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                    const BusinessProfileScreen()));
                      }),
                      _item(context, PhosphorIconsRegular.briefcase,
                          'My Bids', () async {
                        if (!await requireLogin(context)) return;
                        if (!context.mounted) return;
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                    MyBidsScreen(onOpenTender: onOpenTender)));
                      }),
                      _item(context, PhosphorIconsRegular.bookmarkSimple,
                          'Saved Tenders', () async {
                        if (!await requireLogin(context)) return;
                        if (!context.mounted) return;
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                    SavedScreen(onOpenTender: onOpenTender)));
                      }),
                      _item(context, PhosphorIconsRegular.tray,
                          'Meri Requests', () async {
                        if (!await requireLogin(context)) return;
                        if (!context.mounted) return;
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const RequestsScreen()));
                      }, last: true),
                    ]),
                    const SizedBox(height: 12),
                    _menuCard([
                      _item(context, PhosphorIconsRegular.bellRinging,
                          'My Alerts', () async {
                        if (!await requireLogin(context)) return;
                        if (!context.mounted) return;
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                    AlertsScreen(onOpenTender: onOpenTender)));
                      }),
                      _item(context, PhosphorIconsRegular.calendarBlank,
                          'Tender Calendar', () async {
                        if (!await requireLogin(context)) return;
                        if (!context.mounted) return;
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => CalendarScreen(
                                    onOpenTender: onOpenTender)));
                      }),
                      _item(context, PhosphorIconsRegular.folderOpen,
                          'Document Vault', () async {
                        if (!await requireLogin(context)) return;
                        if (!context.mounted) return;
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const VaultScreen()));
                      }),
                      _item(context, PhosphorIconsRegular.chartLine,
                          'Market Jaankari', () async {
                        if (!await requireLogin(context)) return;
                        if (!context.mounted) return;
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                    MarketScreen(onOpenTender: onOpenTender)));
                      }, last: true),
                    ]),
                    const SizedBox(height: 12),
                    _menuCard([
                      _item(context, PhosphorIconsRegular.crown,
                          'Plans & Subscription', () {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const PlansScreen()));
                      }),
                      _item(context, PhosphorIconsRegular.headset,
                          'Expert Support', () async {
                        if (!await requireLogin(context)) return;
                        if (!context.mounted) return;
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const SupportScreen()));
                      }),
                      _item(context, PhosphorIconsRegular.chatCircleDots,
                          'Expert Chat', () async {
                        if (!await requireLogin(context)) return;
                        if (!context.mounted) return;
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const ChatScreen()));
                      }),
                      _item(context, PhosphorIconsRegular.info,
                          'BidMitra Ke Baare Me', () {
                        showAboutDialog(
                          context: context,
                          applicationName: 'BidMitra',
                          applicationVersion: '1.4.0',
                          applicationLegalese:
                              'BidMitra — Your Partner from Bid to Win.\nPoore India ke live sarkari tender, ek hi jagah. Data sarkari portalon se khud jama kiya jata hai.',
                        );
                      }, last: true),
                    ]),
                    if (loggedIn) ...[
                      const SizedBox(height: 18),
                      TextButton(
                        onPressed: () async {
                          await session.logout();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('Logout ho gaya.')));
                          }
                        },
                        child: const Text('Logout',
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: Color(Brand.secondary))),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Text(
                      '${bookmarks.all.length} tender save • ${myBids.count} bids track ho rahi hain\nApp version 1.4.0',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 12, height: 1.5, color: Color(Brand.muted)),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _header(BuildContext context, bool loggedIn, AppUser? u) {
    final name = loggedIn ? u!.displayName : 'Guest User';
    final initial = name.isNotEmpty ? name.trim()[0].toUpperCase() : 'G';
    final planLabel = !loggedIn
        ? 'Free Plan'
        : (u!.plan == 'free'
            ? 'Free Plan'
            : u.plan == 'pro'
                ? 'Pro Plan'
                : 'Business Plan');
    return Container(
      color: const Color(Brand.navy),
      padding: EdgeInsets.fromLTRB(
          16, MediaQuery.of(context).padding.top + 18, 16, 20),
      child: Row(
        children: [
          CircleAvatar(
            radius: 27,
            backgroundColor: Colors.white,
            child: Text(initial,
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Color(Brand.navy))),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(planLabel,
                    style: const TextStyle(
                        color: Color(Brand.teal),
                        fontSize: 12,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 1),
                Text(
                  loggedIn
                      ? '+91 ${u!.number}'
                      : 'Login karke profile banaiye',
                  style: const TextStyle(
                      color: Color(0xFFB9C4DC), fontSize: 12),
                ),
              ],
            ),
          ),
          if (!loggedIn)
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
    );
  }

  Widget _menuCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(Brand.cardRadius),
          border: Border.all(color: const Color(Brand.border))),
      child: Column(children: children),
    );
  }

  Widget _item(BuildContext context, IconData icon, String title,
      VoidCallback onTap,
      {bool last = false}) {
    return Container(
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(
                bottom: BorderSide(color: Color(Brand.border))),
      ),
      child: ListTile(
        leading: Icon(icon, color: const Color(Brand.royal), size: 22),
        title: Text(title,
            style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: Color(Brand.navy))),
        trailing: const Icon(PhosphorIconsRegular.caretRight,
            size: 16, color: Color(Brand.muted)),
        onTap: onTap,
      ),
    );
  }
}
