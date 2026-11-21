import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../api.dart';
import '../models.dart';
import '../push.dart';
import '../recent.dart';
import '../session.dart';
import '../utils.dart';
import '../widgets.dart';
import 'alerts.dart';
import 'business_profile.dart';
import 'calendar.dart';
import 'categories.dart';
import 'chat.dart';
import 'loc_prefs.dart';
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
  List<Tender> _highValue = [];
  int? _personalTotal;
  bool _loading = true;
  String? _error;
  bool _personalApplied = false;
  bool _locApplied = false;

  // Pagination — ek baar me 10 tender, scroll par aage ke
  final ScrollController _scroll = ScrollController();
  int _page = 1;
  bool _hasMore = false;
  bool _loadingMore = false;
  static const int _pageSize = 10;

  String _tier = '';

  String _tierKey() {
    final lp = session.user?.locPrefs;
    final loc = lp == null
        ? 'none'
        : '${lp.allIndia}|${lp.states.join(',')}|${lp.districts.join(',')}|${lp.cities.join(',')}';
    return '${session.isLoggedIn}|${session.user?.plan ?? ''}|${session.user?.sectors.join(',') ?? ''}|$loc';
  }

  bool _wantPersonal() {
    if (!session.isLoggedIn) return false;
    final u = session.user;
    if (u == null) return false;
    return u.sectors.isNotEmpty ||
        (u.locPrefs != null && !u.locPrefs!.allIndia);
  }

  @override
  void initState() {
    super.initState();
    _tier = _tierKey();
    session.addListener(_onSessionChange);
    recentTenders.addListener(_onRecentChange);
    _scroll.addListener(_onScroll);
    _load();
  }

  @override
  void dispose() {
    session.removeListener(_onSessionChange);
    recentTenders.removeListener(_onRecentChange);
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 500) {
      _loadMore();
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    try {
      final page = await fetchTenders(
          sort: 'new',
          limit: _pageSize,
          page: _page + 1,
          personal: _wantPersonal());
      if (!mounted) return;
      final seen = _latest.map((t) => t.id).toSet();
      setState(() {
        _latest.addAll(page.tenders.where((t) => !seen.contains(t.id)));
        _page++;
        _hasMore = _latest.length < page.total;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
    }
  }

  void _onRecentChange() {
    if (mounted) setState(() {});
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
      // Login + pasand (category ya location) set ho to Home par sirf wahi tender
      final wantPersonal = _wantPersonal();
      final results = await Future.wait([
        fetchStats(),
        fetchMeta(),
        fetchTenders(
            sort: 'new', limit: _pageSize, page: 1, personal: wantPersonal),
      ]);
      if (!mounted) return;
      final page = results[2] as TenderPage;
      setState(() {
        _stats = results[0] as AppStats;
        _meta = results[1] as AppMeta;
        _latest = page.tenders;
        _personalApplied = page.personalApplied;
        _locApplied = page.locApplied;
        _personalTotal =
            (page.personalApplied || page.locApplied) ? page.total : null;
        _page = 1;
        _hasMore = _latest.length < page.total;
        _loading = false;
      });
      // Sabse bade tender — alag se, iske fail hone par Home nahi rukta
      try {
        final ins = await fetchInsights();
        if (!mounted) return;
        final raw = (ins['highValue'] as List?) ?? [];
        setState(() {
          _highValue = raw
              .map((e) => Tender.fromJson((e as Map).cast<String, dynamic>()))
              .take(5)
              .toList();
        });
      } catch (_) {
        // Market jaankari na mile to Home bina uske chalega
      }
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
          controller: _scroll,
          slivers: [
            SliverToBoxAdapter(child: _header()),
            if (_loading)
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, __) => const SkeletonTenderCard(),
                  childCount: 4,
                ),
              )
            else if (_error != null)
              SliverFillRemaining(
                  child: ErrorView(message: _error!, onRetry: _load))
            else ...[
              SliverToBoxAdapter(child: _statsBoxes()),
              SliverToBoxAdapter(child: _trustStrip()),
              SliverToBoxAdapter(child: _guidanceCard()),
              if (session.isLoggedIn &&
                  (session.user?.sectors.isEmpty ?? false))
                SliverToBoxAdapter(child: _interestPrompt()),
              SliverToBoxAdapter(child: _categories()),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                                (_personalApplied || _locApplied)
                                    ? 'Recommended — Aapke Liye'
                                    : 'Naye Tenders',
                                style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                    color: Color(Brand.navy))),
                          ),
                          if (_personalTotal != null)
                            Text('$_personalTotal tender',
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(Brand.muted))),
                        ],
                      ),
                      if (session.isLoggedIn &&
                          session.user?.locPrefs != null)
                        Row(
                          children: [
                            const Icon(PhosphorIconsRegular.mapPin,
                                size: 13, color: Color(Brand.muted)),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(session.user!.locPrefs!.summary,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(Brand.muted))),
                            ),
                            GestureDetector(
                              onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const LocPrefsScreen())),
                              child: const Text('Badliye',
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Color(Brand.royal))),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
              if ((_personalApplied || _locApplied) && _latest.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: Text(
                      'Aapki pasand me abhi koi naya tender nahi hai. Explore me saare tender dekh sakte hain.',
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
              if (_loadingMore)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                        child: CircularProgressIndicator(
                            color: Color(Brand.royal))),
                  ),
                )
              else if (_hasMore && _latest.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                    child: OutlinedButton(
                      onPressed: _loadMore,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(Brand.buttonRadius)),
                      ),
                      child: const Text('Aur Tender Dekhiye',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Color(Brand.royal))),
                    ),
                  ),
                ),
              if (recentTenders.all.isNotEmpty)
                SliverToBoxAdapter(child: _recentStrip()),
              if (_highValue.isNotEmpty)
                SliverToBoxAdapter(child: _highValueSection()),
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
              Stack(
                clipBehavior: Clip.none,
                children: [
                  IconButton(
                    onPressed: () async {
                      final nav = Navigator.of(context);
                      if (!await requireLogin(context)) return;
                      await nav.push(MaterialPageRoute(
                          builder: (_) => NotificationsScreen(
                              onOpenTender: widget.onOpenTender)));
                      Push.refreshUnread();
                    },
                    icon: const Icon(PhosphorIconsRegular.bell,
                        color: Colors.white, size: 23),
                  ),
                  Positioned(
                    right: 1,
                    top: 1,
                    child: ValueListenableBuilder<int>(
                      valueListenable: Push.unread,
                      builder: (_, n, __) => n <= 0
                          ? const SizedBox.shrink()
                          : Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(
                                  color: const Color(Brand.danger),
                                  borderRadius: BorderRadius.circular(9)),
                              child: Text(n > 99 ? '99+' : '$n',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800)),
                            ),
                    ),
                  ),
                ],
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

  /// Blueprint Screen 04 — chaar sankhya dabbe:
  /// Live Tender / Aaj Naye / Aapke Liye (matching) / Band Hone Wale
  Widget _statsBoxes() {
    final s = _stats!;
    final boxes = <(String, String)>[
      (fmtCount(s.totalLive), 'Live Tender'),
      (fmtCount(s.todayNew), 'Aaj Naye'),
      (_personalTotal != null ? fmtCount(_personalTotal!) : '–', 'Aapke Liye'),
      (fmtCount(s.closingSoon), 'Band Hone Wale'),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Container(
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(Brand.cardRadius),
            border: Border.all(color: const Color(Brand.border))),
        child: Row(
          children: [
            for (var i = 0; i < boxes.length; i++) ...[
              if (i > 0)
                Container(
                    width: 1, height: 44, color: const Color(Brand.border)),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    children: [
                      Text(boxes[i].$1,
                          style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Color(Brand.navy))),
                      const SizedBox(height: 2),
                      Text(boxes[i].$2,
                          style: const TextStyle(
                              fontSize: 12, color: Color(Brand.muted))),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Bharosa patti — live sankhya ke saath (stats API se, haath se likhi nahi).
  Widget _trustStrip() {
    final s = _stats;
    if (s == null) return const SizedBox.shrink();
    String fmt(int v) => v
        .toString()
        .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(PhosphorIconsFill.sealCheck,
              size: 16, color: Color(Brand.teal)),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '${fmt(s.totalLive)}+ Live Tender • ${s.statesCovered} Rajya • 55 Portal — roz taaza',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(Brand.secondary)),
            ),
          ),
        ],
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

  /// Blueprint Screen 04 — Recently Viewed (phone par rakhi soochi)
  Widget _recentStrip() {
    final items = recentTenders.all;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 20, 16, 8),
          child: Text('Haal Me Dekhe Hue',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(Brand.navy))),
        ),
        SizedBox(
          height: 96,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final t = items[i];
              return InkWell(
                onTap: () => widget.onOpenTender(t),
                borderRadius: BorderRadius.circular(Brand.cardRadius),
                child: Container(
                  width: 230,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(Brand.cardRadius),
                      border: Border.all(color: const Color(Brand.border))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 13,
                              height: 1.35,
                              fontWeight: FontWeight.w600,
                              color: Color(Brand.navy))),
                      const Spacer(),
                      Text(
                        [
                          t.sectorLabel,
                          if (t.daysLeft != null) '${t.daysLeft} din bache'
                        ].join('  •  '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12, color: Color(Brand.muted)),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  /// Blueprint Screen 04 — High-Value Opportunities (insights se)
  Widget _highValueSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 20, 16, 4),
          child: Text('Sabse Bade Tender',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(Brand.navy))),
        ),
        for (final t in _highValue)
          TenderCard(tender: t, onTap: () => widget.onOpenTender(t)),
      ],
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
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
          child: Row(
            children: [
              const Text('Categories',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(Brand.navy))),
              const Spacer(),
              InkWell(
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => CategoriesScreen(
                            onOpenExplore: widget.onOpenExplore))),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Sabhi Dekhiye',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(Brand.royal))),
                    SizedBox(width: 2),
                    Icon(PhosphorIconsRegular.caretRight,
                        size: 14, color: Color(Brand.royal)),
                  ],
                ),
              ),
            ],
          ),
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
