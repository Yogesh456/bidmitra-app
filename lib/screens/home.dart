import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../api.dart';
import '../models.dart';
import '../session.dart';
import '../utils.dart';
import '../widgets.dart';
import 'alerts.dart';
import 'business_profile.dart';
import 'calendar.dart';
import 'chat.dart';
import 'notifications.dart';
import 'support.dart';
import 'vault.dart';

class HomeScreen extends StatefulWidget {
  final void Function(Tender) onOpenTender;
  final void Function({String? sector}) onOpenExplore;
  const HomeScreen(
      {super.key, required this.onOpenTender, required this.onOpenExplore});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  AppStats? _stats;
  AppMeta? _meta;
  List<Tender> _latest = [];
  bool _loading = true;
  String? _error;
  bool _personalApplied = false;

  String _tier = '';

  String _tierKey() =>
      '${session.isLoggedIn}|${session.user?.plan ?? ''}|${session.user?.sectors.join(',') ?? ''}';

  @override
  void initState() {
    super.initState();
    _tier = _tierKey();
    session.addListener(_onSessionChange);
    _load();
  }

  @override
  void dispose() {
    session.removeListener(_onSessionChange);
    super.dispose();
  }

  // Login/logout ya plan badle to list taaza karo — paid par details khulti hain,
  // logout par band ho jati hain. Sirf tier badalne par hi reload (baar-baar nahi).
  void _onSessionChange() {
    final k = _tierKey();
    if (k != _tier) {
      _tier = k;
      if (mounted) _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // Login + profile me category set ho to Home par sirf wahi tender
      final wantPersonal =
          session.isLoggedIn && (session.user?.sectors.isNotEmpty ?? false);
      final results = await Future.wait([
        fetchStats(),
        fetchMeta(),
        fetchTenders(sort: 'new', limit: 10, personal: wantPersonal),
      ]);
      if (!mounted) return;
      setState(() {
        _stats = results[0] as AppStats;
        _meta = results[1] as AppMeta;
        _latest = (results[2] as TenderPage).tenders;
        _personalApplied = (results[2] as TenderPage).personalApplied;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Internet ya server se sampark nahi ho paya. Dobara koshish kijiye.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      body: RefreshIndicator(
        onRefresh: _load,
        color: const Color(Brand.royal),
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _header()),
            if (_loading)
              const SliverFillRemaining(child: LoadingView())
            else if (_error != null)
              SliverFillRemaining(
                  child: ErrorView(message: _error!, onRetry: _load))
            else ...[
              SliverToBoxAdapter(child: _statsLine()),
              SliverToBoxAdapter(child: _guidanceCard()),
              if (session.isLoggedIn &&
                  (session.user?.sectors.isEmpty ?? false))
                SliverToBoxAdapter(child: _interestPrompt()),
              SliverToBoxAdapter(child: _categories()),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
                  child: Text(
                      _personalApplied
                          ? 'Aapki Category Ke Tender'
                          : 'Naye Tenders',
                      style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Color(Brand.navy))),
                ),
              ),
              if (_personalApplied && _latest.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: Text(
                      'Aapki category me abhi koi naya tender nahi hai. Explore me saare tender dekh sakte hain.',
                      style:
                          TextStyle(color: Color(Brand.secondary), height: 1.5),
                    ),
                  ),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => TenderCard(
                        tender: _latest[i],
                        onTap: () => widget.onOpenTender(_latest[i])),
                    childCount: _latest.length,
                  ),
                ),
              SliverToBoxAdapter(child: _services()),
              const SliverToBoxAdapter(child: SizedBox(height: 20)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Container(
      color: const Color(Brand.navy),
      padding: EdgeInsets.fromLTRB(
          16, MediaQuery.of(context).padding.top + 14, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('BidMitra',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    AnimatedBuilder(
                      animation: session,
                      builder: (_, __) {
                        final u = session.user;
                        final sub = session.isLoggedIn &&
                                u != null &&
                                u.name.isNotEmpty
                            ? 'Namaste, ${u.name.split(' ').first} — aapki category ke naye tender'
                            : 'Aapki category ke naye tender';
                        return Text(sub,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Color(0xFFB9C4DC), fontSize: 12));
                      },
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () async {
                  final nav = Navigator.of(context);
                  if (!await requireLogin(context)) return;
                  nav.push(MaterialPageRoute(
                      builder: (_) => NotificationsScreen(
                          onOpenTender: widget.onOpenTender)));
                },
                icon: const Icon(PhosphorIconsRegular.bell,
                    color: Colors.white, size: 23),
              ),
            ],
          ),
          const SizedBox(height: 14),
          InkWell(
            onTap: () => widget.onOpenExplore(),
            borderRadius: BorderRadius.circular(Brand.buttonRadius),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius:
                      BorderRadius.circular(Brand.buttonRadius)),
              child: const Row(
                children: [
                  Icon(PhosphorIconsRegular.magnifyingGlass,
                      size: 19, color: Color(Brand.muted)),
                  SizedBox(width: 9),
                  Text('Tender khojiye...',
                      style:
                          TextStyle(color: Color(Brand.muted), fontSize: 13)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Ek shaant pankti — dashboard ke bade dabbe nahi (v2 design)
  Widget _statsLine() {
    final s = _stats!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Text(
        '${fmtCount(s.totalLive)} live tender  •  ${s.statesCovered} rajya  •  ${fmtCount(s.todayNew)} aaj naye',
        style: const TextStyle(fontSize: 12, color: Color(Brand.muted)),
      ),
    );
  }

  /// Expert guidance ka pravesh — BidMitra sirf jaankari nahi,
  /// filing aur margdarshan bhi deta hai (user ka order, 2026-11-19).
  Widget _guidanceCard() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: InkWell(
        onTap: () async {
          final nav = Navigator.of(context);
          if (!await requireLogin(context)) return;
          nav.push(MaterialPageRoute(builder: (_) => const ChatScreen()));
        },
        borderRadius: BorderRadius.circular(Brand.cardRadius),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: const Color(Brand.tint),
              borderRadius: BorderRadius.circular(Brand.cardRadius)),
          child: const Row(
            children: [
              Icon(PhosphorIconsRegular.headset,
                  size: 26, color: Color(Brand.royal)),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Expert Se Guidance Lijiye',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Color(Brand.navy))),
                    SizedBox(height: 2),
                    Text(
                      'Tender samajhna, eligibility ya filing — expert se baat kijiye.',
                      style: TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          color: Color(Brand.secondary)),
                    ),
                  ],
                ),
              ),
              Icon(PhosphorIconsRegular.caretRight,
                  size: 18, color: Color(Brand.royal)),
            ],
          ),
        ),
      ),
    );
  }

  /// Category set na ho to chunne ka nimantran — iske baad Home personal ho jata hai.
  Widget _interestPrompt() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: InkWell(
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const BusinessProfileScreen())),
        borderRadius: BorderRadius.circular(Brand.cardRadius),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(Brand.cardRadius),
              border: Border.all(color: const Color(Brand.border))),
          child: const Row(
            children: [
              Icon(PhosphorIconsRegular.slidersHorizontal,
                  size: 20, color: Color(Brand.royal)),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Apni category chuniye — phir yahan sirf aapki category ke tender dikhenge.',
                  style: TextStyle(
                      fontSize: 13, height: 1.45, color: Color(Brand.navy)),
                ),
              ),
              Icon(PhosphorIconsRegular.caretRight,
                  size: 16, color: Color(Brand.muted)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _services() {
    final items = <(IconData, String, Widget)>[
      (
        PhosphorIconsRegular.bellRinging,
        'My Alerts',
        AlertsScreen(onOpenTender: widget.onOpenTender)
      ),
      (
        PhosphorIconsRegular.calendarBlank,
        'Calendar',
        CalendarScreen(onOpenTender: widget.onOpenTender)
      ),
      (PhosphorIconsRegular.headset, 'Expert Madad', const SupportScreen()),
      (PhosphorIconsRegular.folderOpen, 'Documents', const VaultScreen()),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Container(
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(Brand.cardRadius),
            border: Border.all(color: const Color(Brand.border))),
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0)
                Container(
                    width: 1, height: 44, color: const Color(Brand.border)),
              Expanded(
                child: InkWell(
                  onTap: () async {
                    final nav = Navigator.of(context);
                    if (!await requireLogin(context)) return;
                    nav.push(MaterialPageRoute(builder: (_) => items[i].$3));
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Column(
                      children: [
                        Icon(items[i].$1,
                            size: 21, color: const Color(Brand.royal)),
                        const SizedBox(height: 5),
                        Text(items[i].$2,
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(Brand.navy))),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _categories() {
    final sectors = _meta!.sectors.where((s) => s.count > 0).toList();
    if (sectors.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 20, 16, 8),
          child: Text('Category',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(Brand.navy))),
        ),
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: sectors.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final s = sectors[i];
              return ActionChip(
                label: Text(s.label,
                    style: const TextStyle(
                        fontSize: 13, color: Color(Brand.navy))),
                backgroundColor: Colors.white,
                side: const BorderSide(color: Color(Brand.border)),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999)),
                onPressed: () => widget.onOpenExplore(sector: s.key),
              );
            },
          ),
        ),
      ],
    );
  }
}
