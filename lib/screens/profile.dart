import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../bids.dart';
import '../bookmarks.dart';
import '../models.dart';
import '../session.dart';
import '../utils.dart';
import '../widgets.dart';
import 'admin.dart';
import 'agent_intro.dart';
import 'alerts.dart';
import 'business_profile.dart';
import 'calendar.dart';
import 'chat.dart';
import 'loc_prefs.dart';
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
          // Bina login ke Profile me koi option nahi — pehle login/signup
          if (!loggedIn) return _gateView(context);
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
                                builder: (_) => const BusinessProfileScreen()));
                      }),
                      _item(context, PhosphorIconsRegular.mapPin,
                          'Tender Kshetra — Rajya, Jila, City', () async {
                        if (!await requireLogin(context)) return;
                        if (!context.mounted) return;
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const LocPrefsScreen()));
                      }),
                      _item(context, PhosphorIconsRegular.briefcase, 'My Bids',
                          () async {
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
                      _item(context, PhosphorIconsRegular.tray, 'Meri Requests',
                          () async {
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
                      _item(
                          context, PhosphorIconsRegular.lockKey, 'App Password',
                          () async {
                        if (!await requireLogin(context)) return;
                        if (!context.mounted) return;
                        final t = session.token;
                        if (t == null) return;
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => PasswordSetScreen(
                                    token: t,
                                    changeMode:
                                        session.user?.hasPassword ?? false)));
                      }),
                      _item(context, PhosphorIconsRegular.playCircle,
                          'BidMitra Agent — Introduction', () {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                    const AgentIntroScreen(fromProfile: true)));
                      }),
                      _item(context, PhosphorIconsRegular.info,
                          'BidMitra Ke Baare Me', () {
                        showAboutDialog(
                          context: context,
                          applicationName: 'BidMitra',
                          applicationVersion: '1.11.0',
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
                      '${bookmarks.all.length} tender save • ${myBids.count} bids track ho rahi hain',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 12, height: 1.5, color: Color(Brand.muted)),
                    ),
                    const SecretVersionText(),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Bina login ke Profile tab — koi menu nahi, sirf login/signup ka raasta.
  Widget _gateView(BuildContext context) {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Container(
          color: const Color(Brand.navy),
          padding: EdgeInsets.fromLTRB(
              16, MediaQuery.of(context).padding.top + 22, 16, 24),
          child: const Column(
            children: [
              CircleAvatar(
                radius: 27,
                backgroundColor: Colors.white,
                child: Icon(PhosphorIconsRegular.user,
                    size: 26, color: Color(Brand.navy)),
              ),
              SizedBox(height: 10),
              Text('Profile',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w700)),
              SizedBox(height: 3),
              Text('Profile ke saare option login ke baad hi dikhte hain.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFFB9C4DC), fontSize: 12)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(Brand.cardRadius),
                    border: Border.all(color: const Color(Brand.border))),
                child: const Row(
                  children: [
                    Icon(PhosphorIconsRegular.lockKey,
                        size: 22, color: Color(Brand.royal)),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                          'Business Profile, My Bids, Alerts, Document Vault aur Expert Support — ye sab login ke baad hi khulta hai.',
                          style: TextStyle(
                              fontSize: 13,
                              height: 1.45,
                              color: Color(Brand.secondary))),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const LoginScreen())),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(Brand.royal),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Login Kijiye',
                    style:
                        TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const LoginScreen(signup: true))),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(Brand.royal),
                  side: const BorderSide(color: Color(Brand.royal)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Naya Account Banaiye (Sign Up)',
                    style:
                        TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              ),
              const SizedBox(height: 18),
              const SecretVersionText(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _header(BuildContext context, bool loggedIn, AppUser? u) {
    final name = u!.displayName;
    final initial = name.isNotEmpty ? name.trim()[0].toUpperCase() : 'G';
    final planLabel = u.plan == 'free'
        ? 'Free Plan'
        : u.plan == 'pro'
            ? 'Pro Plan'
            : 'Business Plan';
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
                  '+91 ${u.number}',
                  style:
                      const TextStyle(color: Color(0xFFB9C4DC), fontSize: 12),
                ),
              ],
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
          borderRadius: BorderRadius.circular(Brand.cardRadius),
          border: Border.all(color: const Color(Brand.border))),
      child: Column(children: children),
    );
  }

  Widget _item(
      BuildContext context, IconData icon, String title, VoidCallback onTap,
      {bool last = false}) {
    return Container(
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: Color(Brand.border))),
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
