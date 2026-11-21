import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';
import 'push.dart';
import 'utils.dart';
import 'bookmarks.dart';
import 'custom_alerts.dart';
import 'recent.dart';
import 'session.dart';
import 'bids.dart';
import 'screens/agent_intro.dart';
import 'screens/home.dart';
import 'screens/loc_prefs.dart';
import 'screens/explore.dart';
import 'screens/saved.dart';
import 'screens/my_bids.dart';
import 'screens/profile.dart';
import 'screens/details.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // en_IN tarikh-data pehle se load — iske bina DateFormat error deta hai
  // aur Details page blank ho jata hai (v1.0.0 ki gadbad, v1.0.1 me fix).
  try {
    await initializeDateFormatting('en_IN', null);
  } catch (_) {
    // fmtDate ke paas haath-wala fallback hai — app rukega nahi
  }
  bookmarks.load();
  recentTenders.load();
  customAlerts.load();
  session.load();
  myBids.load();
  runApp(const BidMitraApp());
  // Push notification vyavastha (FCM) — peeche se set hoti hai, app nahi rukta
  Push.init();
}

class BidMitraApp extends StatelessWidget {
  const BidMitraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BidMitra',
      navigatorKey: appNavigatorKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(Brand.royal),
            primary: const Color(Brand.royal)),
        scaffoldBackgroundColor: const Color(Brand.bg),
        fontFamily: 'Roboto',
        useMaterial3: true,
      ),
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ac;
  late final Animation<double> _agentIn;
  late final Animation<Offset> _agentSlide;
  late final Animation<double> _nameIn;
  late final Animation<double> _tagIn;
  late final Animation<double> _chipsIn;
  late final Animation<double> _glow;

  @override
  void initState() {
    super.initState();
    _ac = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2400));
    _agentIn = CurvedAnimation(
        parent: _ac,
        curve: const Interval(0.0, 0.45, curve: Curves.easeOutBack));
    _agentSlide = Tween<Offset>(begin: const Offset(0, 0.55), end: Offset.zero)
        .animate(CurvedAnimation(
            parent: _ac,
            curve: const Interval(0.0, 0.45, curve: Curves.easeOutCubic)));
    _nameIn = CurvedAnimation(
        parent: _ac, curve: const Interval(0.30, 0.60, curve: Curves.easeOut));
    _tagIn = CurvedAnimation(
        parent: _ac, curve: const Interval(0.50, 0.75, curve: Curves.easeOut));
    _chipsIn = CurvedAnimation(
        parent: _ac, curve: const Interval(0.65, 1.0, curve: Curves.easeOut));
    _glow = CurvedAnimation(parent: _ac, curve: Curves.easeInOut);
    _ac.forward();
    Future.delayed(const Duration(milliseconds: 2500), () async {
      if (!mounted) return;
      // Pehli baar: splash ke baad vikalp — Introduction ya seedha app;
      // vikalp ho chuka ho to purana parichay/MainShell.
      bool agentSeen = false;
      bool seen = false;
      try {
        final p = await SharedPreferences.getInstance();
        agentSeen = p.getBool('bm_agent_intro_v1') ?? false;
        seen = p.getBool('bm_onboarded_v1') ?? false;
      } catch (_) {}
      if (!mounted) return;
      Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (_) => !agentSeen
                  ? const IntroChoiceScreen()
                  : (seen ? const MainShell() : const OnboardingScreen())));
    });
  }

  @override
  void dispose() {
    _ac.dispose();
    super.dispose();
  }

  Widget _chip(String label, double delay) {
    return FadeTransition(
      opacity: _chipsIn,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
        decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.10),
            border: Border.all(color: Colors.white24),
            borderRadius: BorderRadius.circular(999)),
        child: Text(label,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(Brand.navy),
      body: AnimatedBuilder(
        animation: _ac,
        builder: (_, __) {
          final glowScale = 1.0 + 0.25 * _glow.value;
          return Stack(
            children: [
              // Halki chamak — do gole, hamesha bilkul beech me
              Center(
                child: Transform.scale(
                  scale: glowScale,
                  child: Container(
                    width: 300,
                    height: 300,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(Brand.royal)
                            .withValues(alpha: 0.20 + 0.10 * _glow.value)),
                  ),
                ),
              ),
              Center(
                child: Transform.scale(
                  scale: 0.7 + 0.3 * _glow.value,
                  child: Container(
                    width: 215,
                    height: 215,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(Brand.teal)
                            .withValues(alpha: 0.14 + 0.08 * _glow.value)),
                  ),
                ),
              ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SlideTransition(
                      position: _agentSlide,
                      child: FadeTransition(
                        opacity: _agentIn,
                        child: Container(
                          width: 168,
                          height: 168,
                          decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(34),
                              border: Border.all(
                                  color: const Color(Brand.teal), width: 3),
                              boxShadow: const [
                                BoxShadow(
                                    color: Colors.black38,
                                    blurRadius: 24,
                                    offset: Offset(0, 10))
                              ]),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(31),
                            child: Padding(
                              padding: const EdgeInsets.all(19),
                              child: Image.asset('assets/icon/icon-mark.png',
                                  fit: BoxFit.contain),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    FadeTransition(
                      opacity: _nameIn,
                      child: const Text('BidMitra',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 36,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5)),
                    ),
                    const SizedBox(height: 6),
                    FadeTransition(
                      opacity: _tagIn,
                      child: const Text('Your Partner from Bid to Win',
                          style: TextStyle(
                              color: Color(0xFFB9C4DC), fontSize: 13)),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _chip('Find.', 0),
                        const SizedBox(width: 8),
                        _chip('Bid.', 1),
                        const SizedBox(width: 8),
                        _chip('Win.', 2),
                      ],
                    ),
                    const SizedBox(height: 34),
                    SizedBox(
                      width: 120,
                      child: LinearProgressIndicator(
                        value: _ac.value,
                        minHeight: 3,
                        backgroundColor: Colors.white12,
                        color: const Color(Brand.teal),
                      ),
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
}

/// Pehli baar ka parichay — 3 screen, skip ke saath. Ek baar dikhe to
/// dobara nahi (SharedPreferences me nishan).
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pc = PageController();
  int _page = 0;

  static const _pages = <(IconData, String, String)>[
    (
      PhosphorIconsRegular.magnifyingGlass,
      'Saare Sarkari Tender, Ek Jagah',
      '36 rajyon ke 55 portal se 15,000+ live tender — roz taaza, bina kahin bhatke hue.'
    ),
    (
      PhosphorIconsRegular.bellRinging,
      'Aapke Kaam ke Tender, Sabse Pehle',
      'Apni category aur rajya chuniye — naye tender aur band hone ki chetaavni samay par milti hai.'
    ),
    (
      PhosphorIconsRegular.handshake,
      'Bid Se Jeet Tak Saath',
      'Document Vault, bid ki taiyaari aur expert madad — har kadam par BidMitra aapke saath hai.'
    ),
  ];

  Future<void> _finish() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool('bm_onboarded_v1', true);
    } catch (_) {}
    if (!mounted) return;
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => const MainShell()));
  }

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final last = _page == _pages.length - 1;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _finish,
                child: const Text('Skip',
                    style: TextStyle(
                        color: Color(Brand.muted),
                        fontWeight: FontWeight.w600)),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pc,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) {
                  final p = _pages[i];
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(32, 24, 32, 8),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 104,
                          height: 104,
                          decoration: const BoxDecoration(
                              color: Color(Brand.tint), shape: BoxShape.circle),
                          child: Icon(p.$1,
                              size: 50, color: const Color(Brand.royal)),
                        ),
                        const SizedBox(height: 28),
                        Text(p.$2,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                color: Color(Brand.navy),
                                height: 1.3)),
                        const SizedBox(height: 12),
                        Text(p.$3,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 14,
                                height: 1.6,
                                color: Color(Brand.secondary))),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int i = 0; i < _pages.length; i++)
                  Container(
                    width: i == _page ? 22 : 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                        color: i == _page
                            ? const Color(Brand.royal)
                            : const Color(Brand.border),
                        borderRadius: BorderRadius.circular(99)),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (last) {
                      _finish();
                    } else {
                      _pc.nextPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOut);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(Brand.royal),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(Brand.buttonRadius))),
                  child: Text(last ? 'Shuru Kijiye' : 'Aage Badhiye',
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 15)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MainShell extends StatefulWidget {
  final int initialTab;
  final String? exploreSector;
  const MainShell({super.key, this.initialTab = 0, this.exploreSector});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;
  String? _exploreSector;
  int _exploreSeed = 0;
  bool _prefsAsked = false;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab;
    _exploreSector = widget.exploreSector;
    // Band app push notification ke tap se khula ho to seedha Notifications
    if (Push.openNotificationsOnStart) {
      Push.openNotificationsOnStart = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Push.openNotifications();
      });
    }
    // Login ke baad location pasand na set ho to ek baar pasand-wala flow kholo
    session.addListener(_maybeAskPrefs);
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _maybeAskPrefs());
  }

  @override
  void dispose() {
    session.removeListener(_maybeAskPrefs);
    super.dispose();
  }

  void _maybeAskPrefs() {
    if (_prefsAsked || !mounted) return;
    if (session.isLoggedIn && session.user?.locPrefs == null) {
      _prefsAsked = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => const LocPrefsScreen(firstRun: true)));
      });
    }
  }

  void _openTender(Tender t) {
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => TenderDetailsScreen(tender: t)));
  }

  void _openExplore({String? sector}) {
    setState(() {
      _exploreSector = sector;
      _exploreSeed++;
      _tab = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(onOpenTender: _openTender, onOpenExplore: _openExplore),
      ExploreScreen(
          key: ValueKey(_exploreSeed),
          initialSector: _exploreSector,
          onOpenTender: _openTender),
      SavedScreen(onOpenTender: _openTender),
      MyBidsScreen(onOpenTender: _openTender),
      ProfileScreen(onOpenTender: _openTender),
    ];
    return Scaffold(
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Color(Brand.border)))),
        child: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          backgroundColor: Colors.white,
          indicatorColor: const Color(Brand.tint),
          destinations: const [
            NavigationDestination(
              icon: Icon(PhosphorIconsRegular.house),
              selectedIcon:
                  Icon(PhosphorIconsFill.house, color: Color(Brand.royal)),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(PhosphorIconsRegular.compass),
              selectedIcon:
                  Icon(PhosphorIconsFill.compass, color: Color(Brand.royal)),
              label: 'Explore',
            ),
            NavigationDestination(
              icon: Icon(PhosphorIconsRegular.bookmarkSimple),
              selectedIcon: Icon(PhosphorIconsFill.bookmarkSimple,
                  color: Color(Brand.royal)),
              label: 'Saved',
            ),
            NavigationDestination(
              icon: Icon(PhosphorIconsRegular.briefcase),
              selectedIcon:
                  Icon(PhosphorIconsFill.briefcase, color: Color(Brand.royal)),
              label: 'My Bids',
            ),
            NavigationDestination(
              icon: Icon(PhosphorIconsRegular.userCircle),
              selectedIcon:
                  Icon(PhosphorIconsFill.userCircle, color: Color(Brand.royal)),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
