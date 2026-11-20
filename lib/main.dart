import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';
import 'utils.dart';
import 'bookmarks.dart';
import 'custom_alerts.dart';
import 'recent.dart';
import 'session.dart';
import 'bids.dart';
import 'screens/agent_intro.dart';
import 'screens/home.dart';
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
}

class BidMitraApp extends StatelessWidget {
  const BidMitraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BidMitra',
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

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1700), () async {
      if (!mounted) return;
      // Pehli baar: BidMitra Agent wala interactive parichay (TRIAL);
      // woh dekha ho to purana 3-screen parichay, phir seedha app.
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
                  ? const AgentIntroScreen()
                  : (seen ? const MainShell() : const OnboardingScreen())));
    });
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(Brand.navy),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(PhosphorIconsFill.handshake, size: 64, color: Colors.white),
            SizedBox(height: 16),
            Text('BidMitra',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5)),
            SizedBox(height: 6),
            Text('Your Partner from Bid to Win',
                style: TextStyle(color: Color(0xFFB9C4DC), fontSize: 13)),
            SizedBox(height: 4),
            Text('Find. Bid. Win.',
                style: TextStyle(
                    color: Color(Brand.teal),
                    fontSize: 13,
                    fontWeight: FontWeight.w700)),
            SizedBox(height: 30),
            CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
          ],
        ),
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
                              color: Color(Brand.tint),
                              shape: BoxShape.circle),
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

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab;
    _exploreSector = widget.exploreSector;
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
            selectedIcon: Icon(PhosphorIconsFill.house,
                color: Color(Brand.royal)),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(PhosphorIconsRegular.compass),
            selectedIcon: Icon(PhosphorIconsFill.compass,
                color: Color(Brand.royal)),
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
            selectedIcon: Icon(PhosphorIconsFill.briefcase,
                color: Color(Brand.royal)),
            label: 'My Bids',
          ),
          NavigationDestination(
            icon: Icon(PhosphorIconsRegular.userCircle),
            selectedIcon: Icon(PhosphorIconsFill.userCircle,
                color: Color(Brand.royal)),
            label: 'Profile',
          ),
        ],
        ),
      ),
    );
  }
}
