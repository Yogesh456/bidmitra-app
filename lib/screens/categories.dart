import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../api.dart';
import '../models.dart';
import '../utils.dart';
import '../widgets.dart';

/// Blueprint Screen 08 — Browse Tender Categories.
/// 18 categories (server ke meta se, blueprint ke exact naam), khoj ke saath.
/// Kisi category par tap = usi sector ke tender Explore me.
class CategoriesScreen extends StatefulWidget {
  final void Function({String? sector}) onOpenExplore;
  const CategoriesScreen({super.key, required this.onOpenExplore});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

/// Har category ka Phosphor icon (blueprint ki 18 categories ke hisaab se)
IconData sectorIcon(String key) {
  switch (key) {
    case 'civil':
      return PhosphorIconsRegular.buildings;
    case 'electrical':
      return PhosphorIconsRegular.lightning;
    case 'it':
      return PhosphorIconsRegular.desktop;
    case 'industrial':
      return PhosphorIconsRegular.factory;
    case 'medical':
      return PhosphorIconsRegular.firstAid;
    case 'transport':
      return PhosphorIconsRegular.truck;
    case 'printing':
      return PhosphorIconsRegular.printer;
    case 'furniture':
      return PhosphorIconsRegular.armchair;
    case 'security':
      return PhosphorIconsRegular.shieldCheck;
    case 'agriculture':
      return PhosphorIconsRegular.plant;
    case 'education':
      return PhosphorIconsRegular.graduationCap;
    case 'solar':
      return PhosphorIconsRegular.sun;
    case 'water':
      return PhosphorIconsRegular.drop;
    case 'manpower':
      return PhosphorIconsRegular.users;
    case 'textile':
      return PhosphorIconsRegular.tShirt;
    case 'food':
      return PhosphorIconsRegular.forkKnife;
    case 'consultancy':
      return PhosphorIconsRegular.briefcase;
    default:
      return PhosphorIconsRegular.squaresFour;
  }
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  AppMeta? _meta;
  bool _loading = true;
  String? _error;
  String _q = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final meta = await fetchMeta();
      if (!mounted) return;
      setState(() {
        _meta = meta;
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
      appBar: AppBar(
        backgroundColor: const Color(Brand.navy),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Categories',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      ),
      body: _loading
          ? const LoadingView()
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : _list(),
    );
  }

  Widget _list() {
    final all = _meta!.sectors;
    final shown = _q.trim().isEmpty
        ? all
        : all
            .where((s) => s.label.toLowerCase().contains(_q.trim().toLowerCase()))
            .toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: TextField(
            onChanged: (v) => setState(() => _q = v),
            decoration: InputDecoration(
              hintText: 'Category khojiye...',
              hintStyle:
                  const TextStyle(color: Color(Brand.muted), fontSize: 13),
              prefixIcon: const Icon(PhosphorIconsRegular.magnifyingGlass,
                  size: 19, color: Color(Brand.muted)),
              filled: true,
              fillColor: Colors.white,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Brand.buttonRadius),
                borderSide: const BorderSide(color: Color(Brand.border)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Brand.buttonRadius),
                borderSide: const BorderSide(color: Color(Brand.border)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Brand.buttonRadius),
                borderSide: const BorderSide(color: Color(Brand.royal)),
              ),
            ),
            style: const TextStyle(fontSize: 13, color: Color(Brand.navy)),
          ),
        ),
        Expanded(
          child: shown.isEmpty
              ? const Center(
                  child: Text('Is naam ki koi category nahi mili.',
                      style: TextStyle(color: Color(Brand.secondary))))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                  itemCount: shown.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final s = shown[i];
                    return InkWell(
                      onTap: () {
                        Navigator.of(context).pop();
                        widget.onOpenExplore(sector: s.key);
                      },
                      borderRadius:
                          BorderRadius.circular(Brand.cardRadius),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 13),
                        decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius:
                                BorderRadius.circular(Brand.cardRadius),
                            border:
                                Border.all(color: const Color(Brand.border))),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                  color: const Color(Brand.tint),
                                  borderRadius: BorderRadius.circular(10)),
                              child: Icon(sectorIcon(s.key),
                                  size: 21, color: const Color(Brand.royal)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(s.label,
                                  style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: Color(Brand.navy))),
                            ),
                            Text('${fmtCount(s.count)} tender',
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(Brand.muted))),
                            const SizedBox(width: 6),
                            const Icon(PhosphorIconsRegular.caretRight,
                                size: 16, color: Color(Brand.muted)),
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
}
