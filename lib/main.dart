import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'models.dart';
import 'utils.dart';
import 'bookmarks.dart';
import 'custom_alerts.dart';
import 'recent.dart';
import 'session.dart';
import 'bids.dart';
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
    Future.delayed(const Duration(milliseconds: 1700), () {
      if (!mounted) return;
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const MainShell()));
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

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;
  String? _exploreSector;
  int _exploreSeed = 0;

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
