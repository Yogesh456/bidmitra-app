import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../models.dart';
import '../session.dart';
import '../utils.dart';
import '../widgets.dart';
import '../bookmarks.dart';
import 'compare.dart';

class SavedScreen extends StatefulWidget {
  final void Function(Tender) onOpenTender;
  const SavedScreen({super.key, required this.onOpenTender});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  bool _compareMode = false;
  final Set<String> _picked = {};

  void _togglePick(Tender t) {
    setState(() {
      if (_picked.contains(t.id)) {
        _picked.remove(t.id);
      } else if (_picked.length < 2) {
        _picked.add(t.id);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Tulna ke liye sirf 2 tender chun sakte hain.')));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: AppBar(
        backgroundColor: const Color(Brand.navy),
        foregroundColor: Colors.white,
        title: const Text('Saved Tenders',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
        elevation: 0,
        actions: [
          TextButton(
            onPressed: () => setState(() {
              _compareMode = !_compareMode;
              _picked.clear();
            }),
            child: Text(_compareMode ? 'Ho Gaya' : 'Tulna Kijiye',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: Listenable.merge([bookmarks, session]),
        builder: (_, __) {
          if (!session.isLoggedIn) {
            return const LoginGateView(feature: 'Saved Tenders');
          }
          final items = bookmarks.all;
          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(30),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(PhosphorIconsRegular.bookmarkSimple,
                        size: 42, color: Color(Brand.muted)),
                    SizedBox(height: 12),
                    Text(
                      'Abhi koi tender save nahi hai.\nKisi tender par bookmark dabakar yahan save kijiye.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(Brand.secondary), height: 1.5),
                    ),
                  ],
                ),
              ),
            );
          }
          return Column(
            children: [
              if (_compareMode)
                Container(
                  width: double.infinity,
                  color: const Color(Brand.tint),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  child: Text(
                    _picked.length < 2
                        ? 'Tulna ke liye 2 tender chuniye (${_picked.length}/2 chune)'
                        : '2 tender chun liye — neeche button dabaiye',
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(Brand.royal)),
                  ),
                ),
              Expanded(
                child: ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final t = items[i];
                    if (!_compareMode) {
                      return TenderCard(
                          tender: t, onTap: () => widget.onOpenTender(t));
                    }
                    final picked = _picked.contains(t.id);
                    return GestureDetector(
                      onTap: () => _togglePick(t),
                      child: Stack(
                        children: [
                          TenderCard(tender: t, onTap: () => _togglePick(t)),
                          if (picked)
                            const Positioned(
                              right: 18,
                              top: 12,
                              child: CircleAvatar(
                                radius: 12,
                                backgroundColor: Color(Brand.teal),
                                child: Icon(PhosphorIconsBold.check,
                                    size: 13, color: Colors.white),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              if (_compareMode && _picked.length == 2)
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          final chosen = items
                              .where((t) => _picked.contains(t.id))
                              .toList();
                          Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => CompareScreen(
                                      a: chosen[0], b: chosen[1])));
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(Brand.royal),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('Dono Ki Tulna Dekhiye',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
