import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../api.dart';
import '../utils.dart';
import '../widgets.dart';

/// Meri Requests — plan aur expert sevaon ki maang, sthiti ke saath.
/// Sthiti dashboard (App Admin) se badalti hai: Nayi → Chal Rahi Hai → Poori.
class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key});

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  List<MyRequest> _items = [];
  bool _loading = true;
  String? _error;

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
      final items = await fetchMyRequests();
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is ApiException
            ? e.message
            : 'Requests load nahi ho payin. Dobara koshish kijiye.';
        _loading = false;
      });
    }
  }

  (Color, Color) _statusColors(String status) {
    switch (status) {
      case 'Poori':
        return (const Color(0xFFDCF5F0), const Color(Brand.teal));
      case 'Chal Rahi Hai':
        return (const Color(0xFFFEF3C7), const Color(0xFFB45309));
      case 'Band':
        return (const Color(Brand.bg), const Color(Brand.muted));
      default: // Nayi
        return (const Color(Brand.tint), const Color(Brand.royal));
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
        title: const Text('Meri Requests',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
      ),
      body: _loading
          ? const LoadingView()
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : _items.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(PhosphorIconsRegular.tray,
                                size: 42, color: Color(Brand.muted)),
                            SizedBox(height: 12),
                            Text(
                              'Abhi tak koi request nahi hai.\nPlan ya expert seva ki request yahan dikhegi, uski sthiti ke saath.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: Color(Brand.secondary),
                                  height: 1.55,
                                  fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      color: const Color(Brand.royal),
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        itemCount: _items.length,
                        itemBuilder: (_, i) => _row(_items[i]),
                      ),
                    ),
    );
  }

  Widget _row(MyRequest r) {
    final (chipBg, chipFg) = _statusColors(r.status);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(Brand.cardRadius),
        border: Border.all(color: const Color(Brand.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.item,
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(Brand.navy))),
                const SizedBox(height: 3),
                Text(
                  '${r.type == 'plan' ? 'Plan' : 'Expert Seva'} • ${fmtDate(r.at)}',
                  style: const TextStyle(
                      fontSize: 12, color: Color(Brand.muted)),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
                color: chipBg, borderRadius: BorderRadius.circular(999)),
            child: Text(r.status,
                style: TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w700, color: chipFg)),
          ),
        ],
      ),
    );
  }
}
