import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../api.dart';
import '../models.dart';
import '../session.dart';
import '../utils.dart';
import '../widgets.dart';

class ExploreScreen extends StatefulWidget {
  final String? initialSector;
  final void Function(Tender) onOpenTender;
  const ExploreScreen(
      {super.key, this.initialSector, required this.onOpenTender});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  AppMeta? _meta;
  String? _state;
  String? _district;
  String? _sector;
  int _minValue = 0;
  String _sort = 'new';
  List<Tender> _items = [];
  int _page = 1;
  int _total = 0;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  String _tier = '';

  String _tierKey() => '${session.isLoggedIn}|${session.user?.plan ?? ''}';

  // Login/plan badle to list taaza — paid par details khulti hain, logout par band.
  void _onSessionChange() {
    final k = _tierKey();
    if (k != _tier) {
      _tier = k;
      if (mounted) _reload();
    }
  }

  bool get _advancedActive =>
      _sector != null || _district != null || _minValue > 0;

  @override
  void initState() {
    super.initState();
    _tier = _tierKey();
    session.addListener(_onSessionChange);
    _sector = widget.initialSector;
    _scrollCtrl.addListener(() {
      if (_scrollCtrl.position.pixels >
              _scrollCtrl.position.maxScrollExtent - 400 &&
          !_loadingMore &&
          _items.length < _total) {
        _loadMore();
      }
    });
    _init();
  }

  Future<void> _init() async {
    try {
      _meta = await fetchMeta();
    } catch (_) {}
    await _reload();
  }

  Future<TenderPage> _fetch(int page) => fetchTenders(
        state: _state,
        district: _district,
        sector: _sector,
        q: _searchCtrl.text,
        sort: _sort,
        page: page,
        minValue: _minValue,
      );

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = null;
      _page = 1;
    });
    try {
      final p = await _fetch(1);
      if (!mounted) return;
      setState(() {
        _items = p.tenders;
        _total = p.total;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Tender load nahi ho paye. Internet jaanch karke dobara koshish kijiye.';
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    setState(() => _loadingMore = true);
    try {
      final p = await _fetch(_page + 1);
      if (!mounted) return;
      setState(() {
        _page++;
        _items.addAll(p.tenders);
        _total = p.total;
        _loadingMore = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  void dispose() {
    session.removeListener(_onSessionChange);
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: AppBar(
        backgroundColor: const Color(Brand.navy),
        foregroundColor: Colors.white,
        title: const Text('Explore',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
        elevation: 0,
      ),
      body: Column(
        children: [
          _searchBar(),
          _filterRow(),
          _sortLine(),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _searchBar() {
    return Container(
      color: const Color(Brand.navy),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: TextField(
        controller: _searchCtrl,
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => _reload(),
        style: const TextStyle(fontSize: 13),
        decoration: InputDecoration(
          hintText: 'Tender khojiye...',
          hintStyle: const TextStyle(fontSize: 13, color: Color(Brand.muted)),
          prefixIcon:
              const Icon(PhosphorIconsRegular.magnifyingGlass, size: 19),
          suffixIcon: IconButton(
            icon: const Icon(PhosphorIconsRegular.x, size: 17),
            onPressed: () {
              _searchCtrl.clear();
              _reload();
            },
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 4),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(Brand.buttonRadius),
              borderSide: BorderSide.none),
        ),
      ),
    );
  }

  /// Ek hi katar — rajya chips + aakhir me Filter (v2 design).
  /// Category, jila, rakam aur sort Filter sheet ke andar hain.
  Widget _filterRow() {
    final states = (_meta?.states ?? []).where((s) => s.count > 0).toList();
    return Container(
      color: const Color(Brand.bg),
      padding: const EdgeInsets.only(top: 12),
      child: SizedBox(
        height: 38,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            _chip('Sab Rajya', _state == null, () {
              setState(() => _state = null);
              _reload();
            }),
            ...states.map((s) => _chip(s.name, _state == s.name, () {
                  setState(() => _state = s.name);
                  _reload();
                })),
            _chip(
                _advancedActive ? 'Filter •' : 'Filter',
                _advancedActive,
                _openFilters,
                icon: PhosphorIconsRegular.slidersHorizontal),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap,
      {IconData? icon}) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        avatar: icon != null
            ? Icon(icon,
                size: 15,
                color: selected ? Colors.white : const Color(Brand.navy))
            : null,
        selected: selected,
        selectedColor: const Color(Brand.royal),
        backgroundColor: Colors.white,
        labelStyle: TextStyle(
            fontSize: 13,
            color: selected ? Colors.white : const Color(Brand.navy),
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500),
        side: const BorderSide(color: Color(Brand.border)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        onSelected: (_) => onTap(),
      ),
    );
  }

  Widget _sortLine() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          InkWell(
            onTap: () {
              setState(() => _sort = _sort == 'new' ? 'closing' : 'new');
              _reload();
            },
            child: Text(
              _sort == 'new' ? 'Naye pehle' : 'Band hone wale pehle',
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(Brand.royal)),
            ),
          ),
          const Spacer(),
          if (!_loading)
            Text('${fmtCount(_total)} tender',
                style:
                    const TextStyle(fontSize: 12, color: Color(Brand.muted))),
        ],
      ),
    );
  }

  Future<void> _openFilters() async {
    final sectors = (_meta?.sectors ?? []).where((s) => s.count > 0).toList();
    final districts = (_meta?.districts ?? []).toList();
    var sector = _sector;
    var district = _district;
    var minValue = _minValue;
    final distCtrl = TextEditingController(text: _district ?? '');
    final applied = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final suggestions = distCtrl.text.trim().isEmpty
              ? <MetaItem>[]
              : districts
                  .where((d) => d.name
                      .toLowerCase()
                      .contains(distCtrl.text.trim().toLowerCase()))
                  .take(6)
                  .toList();
          Widget sheetChip(String label, bool sel, VoidCallback tap) =>
              ChoiceChip(
                label: Text(label),
                selected: sel,
                selectedColor: const Color(Brand.royal),
                backgroundColor: Colors.white,
                labelStyle: TextStyle(
                    fontSize: 13,
                    color: sel ? Colors.white : const Color(Brand.navy),
                    fontWeight: sel ? FontWeight.w700 : FontWeight.w500),
                side: const BorderSide(color: Color(Brand.border)),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999)),
                onSelected: (_) => tap(),
              );
          return Padding(
            padding: EdgeInsets.fromLTRB(
                20, 18, 20, 18 + MediaQuery.of(ctx).viewInsets.bottom),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Filter',
                      style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Color(Brand.navy))),
                  const SizedBox(height: 16),
                  const Text('Category',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(Brand.navy))),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      sheetChip('Sab', sector == null,
                          () => setSheet(() => sector = null)),
                      ...sectors.map((s) => sheetChip(s.label, sector == s.key,
                          () => setSheet(() => sector = s.key))),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text('Jila (District)',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(Brand.navy))),
                  const SizedBox(height: 8),
                  TextField(
                    controller: distCtrl,
                    onChanged: (_) => setSheet(() {}),
                    style: const TextStyle(fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'Jila likhiye — jaise Raipur',
                      hintStyle: const TextStyle(
                          fontSize: 13, color: Color(Brand.muted)),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 11),
                      border: OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(Brand.buttonRadius),
                          borderSide:
                              const BorderSide(color: Color(Brand.border))),
                      enabledBorder: OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(Brand.buttonRadius),
                          borderSide:
                              const BorderSide(color: Color(Brand.border))),
                    ),
                  ),
                  ...suggestions.map((d) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text('${d.name} (${d.count})',
                            style: const TextStyle(fontSize: 13)),
                        onTap: () => setSheet(() {
                          district = d.name;
                          distCtrl.text = d.name;
                        }),
                      )),
                  if (district != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => setSheet(() {
                          district = null;
                          distCtrl.clear();
                        }),
                        child: const Text('Jila hatayein',
                            style: TextStyle(
                                fontSize: 12, color: Color(Brand.royal))),
                      ),
                    ),
                  const SizedBox(height: 10),
                  const Text('Kam Se Kam Rakam',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(Brand.navy))),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (label, v) in [
                        ('Sab', 0),
                        ('₹1 L+', 100000),
                        ('₹10 L+', 1000000),
                        ('₹50 L+', 5000000),
                        ('₹1 Cr+', 10000000),
                      ])
                        sheetChip(label, minValue == v,
                            () => setSheet(() => minValue = v)),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      TextButton(
                        onPressed: () => setSheet(() {
                          sector = null;
                          district = null;
                          minValue = 0;
                          distCtrl.clear();
                        }),
                        child: const Text('Saaf Kijiye',
                            style: TextStyle(
                                fontSize: 13, color: Color(Brand.muted))),
                      ),
                      const Spacer(),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(Brand.royal),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 22, vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                  Brand.buttonRadius)),
                        ),
                        child: const Text('Filter Lagayein',
                            style: TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    // Likha hua jila sujhaav se na chuna ho to bhi, naam milan par le lo
    if (district == null) {
      final typed = distCtrl.text.trim().toLowerCase();
      if (typed.isNotEmpty) {
        for (final d in districts) {
          if (d.name.toLowerCase() == typed) {
            district = d.name;
            break;
          }
        }
      }
    }
    distCtrl.dispose();
    if (applied == true && mounted) {
      setState(() {
        _sector = sector;
        _district = district;
        _minValue = minValue;
      });
      _reload();
    }
  }

  Widget _body() {
    if (_loading) return const LoadingView();
    if (_error != null) return ErrorView(message: _error!, onRetry: _reload);
    if (_items.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: Text('Is filter me koi live tender nahi mila.',
              style: TextStyle(color: Color(Brand.secondary))),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _reload,
      color: const Color(Brand.royal),
      child: ListView.builder(
        controller: _scrollCtrl,
        itemCount: _items.length + 1,
        itemBuilder: (_, i) {
          if (i == _items.length) {
            return Padding(
              padding: const EdgeInsets.all(14),
              child: Center(
                child: Text(
                  _loadingMore
                      ? 'Load ho raha hai…'
                      : 'Kul ${fmtCount(_total)} tender • sab dikh gaye',
                  style:
                      const TextStyle(fontSize: 12, color: Color(Brand.muted)),
                ),
              ),
            );
          }
          final t = _items[i];
          return TenderCard(tender: t, onTap: () => widget.onOpenTender(t));
        },
      ),
    );
  }
}
