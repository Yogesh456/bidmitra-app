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
      // Login + profile me pasand (category) set ho to Home par sirf wahi tender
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
              SliverToBoxAdapter(child: _statsRow()),
              SliverToBoxAdapter(child: _services()),
              if (session.isLoggedIn &&
                  (session.user?.sectors.isEmpty ?? false))
                SliverToBoxAdapter(child: _interestPrompt()),
              SliverToBoxAdapter(child: _categories()),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 2),
                  child: Text(
                      _personalApplied
                          ? 'Aapki Pasand Ke Tender'
                          : 'Naye Tenders',
                      style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: Color(Brand.navy))),
                ),
              ),
              if (_personalApplied && _latest.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16, 10, 16, 4),
                    child: Text(
                      'Aapki pasand ki category me abhi koi naya tender nahi hai. Explore me saare tender dekh sakte hain.',
                      style:
                          TextStyle(color: Color(0xFF555A6E), height: 1.5),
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
              const SliverToBoxAdapter(child: SizedBox(height: 16)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Container(
      color: const Color(Brand.navy),
      padding: EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top + 14, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: AnimatedBuilder(
                  animation: session,
                  builder: (_, __) {
                    final u = session.user;
                    final name = session.isLoggedIn &&
                            u != null &&
                            u.name.isNotEmpty
                        ? ', ${u.name.split(' ').first}'
                        : '';
                    return Text('Namaste$name 🙏',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w800));
                  },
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
          const Text('Aaj ke live tender, aapke liye',
              style: TextStyle(color: Color(0xFFB9C4DC), fontSize: 12.5)),
          const SizedBox(height: 12),
          InkWell(
            onTap: () => widget.onOpenExplore(),
            borderRadius: BorderRadius.circular(999),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999)),
              child: const Row(
                children: [
                  Icon(PhosphorIconsRegular.magnifyingGlass,
                      size: 19, color: Color(0xFF64748B)),
                  SizedBox(width: 9),
                  Text('Tender, vibhaag ya shahar khojiye…',
                      style:
                          TextStyle(color: Color(0xFF64748B), fontSize: 13.5)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statsRow() {
    final s = _stats!;
    final items = [
      (fmtCount(s.totalLive), 'Live Tender'),
      (fmtCount(s.todayNew), 'Aaj Naye'),
      (fmtCount(s.closingSoon), 'Jald Band'),
      ('${s.statesCovered}', 'Rajya Cover'),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 0),
      child: Row(
        children: items
            .map((it) => Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE3E6EF))),
                    child: Column(
                      children: [
                        Text(it.$1,
                            style: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                color: Color(Brand.navy))),
                        const SizedBox(height: 2),
                        Text(it.$2,
                            style: const TextStyle(
                                fontSize: 11, color: Color(0xFF64748B))),
                      ],
                    ),
                  ),
                ))
            .toList(),
      ),
    );
  }

  /// Pasand set na ho to chunne ka nimantran — iske baad Home personal ho jata hai.
  Widget _interestPrompt() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: InkWell(
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const BusinessProfileScreen())),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFDE68A))),
          child: const Row(
            children: [
              Icon(PhosphorIconsRegular.slidersHorizontal,
                  size: 20, color: Color(0xFF92400E)),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Apni pasand chuniye — phir yahan sirf aapke kaam ke tender dikhenge.',
                  style: TextStyle(
                      fontSize: 12.5, height: 1.45, color: Color(0xFF92400E)),
                ),
              ),
              Icon(PhosphorIconsRegular.caretRight,
                  size: 16, color: Color(0xFF92400E)),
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
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Row(
        children: items
            .map((it) => Expanded(
                  child: InkWell(
                    onTap: () async {
                      final nav = Navigator.of(context);
                      if (!await requireLogin(context)) return;
                      nav.push(
                          MaterialPageRoute(builder: (_) => it.$3));
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border:
                              Border.all(color: const Color(0xFFE3E6EF))),
                      child: Column(
                        children: [
                          Icon(it.$1, size: 21, color: const Color(Brand.royal)),
                          const SizedBox(height: 5),
                          Text(it.$2,
                              style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Color(Brand.navy))),
                        ],
                      ),
                    ),
                  ),
                ))
            .toList(),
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
          padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text('Category se dekhiye',
              style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: Color(Brand.navy))),
        ),
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: sectors.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final s = sectors[i];
              return ActionChip(
                label: Text('${s.label} (${s.count})',
                    style: const TextStyle(fontSize: 12.5)),
                backgroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFFD7DCEA)),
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
