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
  String? _sector;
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

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = null;
      _page = 1;
    });
    try {
      final p = await fetchTenders(
        state: _state,
        sector: _sector,
        q: _searchCtrl.text,
        sort: _sort,
        page: 1,
      );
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
      final p = await fetchTenders(
        state: _state,
        sector: _sector,
        q: _searchCtrl.text,
        sort: _sort,
        page: _page + 1,
      );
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
        title: const Text('Tenders Khojiye',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
        elevation: 0,
      ),
      body: Column(
        children: [
          _searchBar(),
          _filters(),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _searchBar() {
    return Container(
      color: const Color(Brand.navy),
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: TextField(
        controller: _searchCtrl,
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => _reload(),
        decoration: InputDecoration(
          hintText: 'Naam, ref no., vibhaag…',
          hintStyle: const TextStyle(fontSize: 13.5, color: Color(0xFF94A3B8)),
          prefixIcon: const Icon(PhosphorIconsRegular.magnifyingGlass, size: 19),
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
              borderRadius: BorderRadius.circular(999),
              borderSide: BorderSide.none),
        ),
      ),
    );
  }

  Widget _filters() {
    final states = (_meta?.states ?? []).where((s) => s.count > 0).toList();
    final sectors = (_meta?.sectors ?? []).where((s) => s.count > 0).toList();
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: [
                _filterChip('Sab Rajya', _state == null,
                    () => setState(() => _state = null), reload: true),
                ...states.map((s) => _filterChip(
                    s.name, _state == s.name,
                    () => setState(() => _state = s.name),
                    reload: true)),
              ],
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: [
                _filterChip('Sab Category', _sector == null,
                    () => setState(() => _sector = null), reload: true),
                ...sectors.map((s) => _filterChip(
                    s.label, _sector == s.key,
                    () => setState(() => _sector = s.key),
                    reload: true)),
                const SizedBox(width: 10),
                _filterChip(
                    _sort == 'new' ? '↕ Naye pehle' : '↕ Band hone wale pehle',
                    false, () {
                  setState(() => _sort = _sort == 'new' ? 'closing' : 'new');
                }, reload: true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String label, bool selected, VoidCallback onTap,
      {bool reload = false}) {
    return Padding(
      padding: const EdgeInsets.only(right: 7),
      child: ChoiceChip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        selected: selected,
        selectedColor: const Color(Brand.royal),
        labelStyle: TextStyle(
            color: selected ? Colors.white : const Color(Brand.navy),
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500),
        side: const BorderSide(color: Color(0xFFD7DCEA)),
        onSelected: (_) {
          onTap();
          if (reload) _reload();
        },
      ),
    );
  }

  Widget _body() {
    if (_loading) return const LoadingView();
    if (_error != null) return ErrorView(message: _error!, onRetry: _reload);
    if (_items.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: Text('Is filter me koi live tender nahi mila.',
              style: TextStyle(color: Color(0xFF555A6E))),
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
                      : 'Kul $_total tender • sab dikh gaye',
                  style:
                      const TextStyle(fontSize: 12, color: Color(0xFF8A90A6)),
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
