import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../bids.dart';
import '../models.dart';
import '../session.dart';
import '../utils.dart';
import '../widgets.dart';
import 'bid_workspace.dart';

/// My Bids — asal bid pipeline: har tender kis stage par hai.
class MyBidsScreen extends StatelessWidget {
  final void Function(Tender)? onOpenTender;
  const MyBidsScreen({super.key, this.onOpenTender});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: AppBar(
        backgroundColor: const Color(Brand.navy),
        foregroundColor: Colors.white,
        title: const Text('My Bids',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
        elevation: 0,
      ),
      body: AnimatedBuilder(
        animation: Listenable.merge([myBids, session]),
        builder: (_, __) {
          if (!session.isLoggedIn) {
            return const LoginGateView(feature: 'My Bids');
          }
          final items = myBids.all;
          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(30),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(PhosphorIconsRegular.briefcase,
                        size: 42, color: Color(Brand.muted)),
                    SizedBox(height: 12),
                    Text(
                      'Abhi koi bid track nahi ho rahi.\nKisi tender ke page par "My Bids me Jodiye" dabaiye — phir woh yahan stage ke saath dikhegi.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(Brand.secondary), height: 1.5),
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.only(top: 8, bottom: 16),
            itemCount: items.length + 1,
            itemBuilder: (_, i) {
              if (i == 0) return _statsHeader(items);
              return _BidCard(entry: items[i - 1], onOpenTender: onOpenTender);
            },
          );
        },
      ),
    );
  }
}

/// Blueprint Screen 13 — upar ki ginati:
/// Kul Bids / Taiyaari Me / Jama Ho Gayi / Jeet
Widget _statsHeader(List<BidEntry> items) {
  final total = items.length;
  final preparing = items.where((e) => e.stage <= 1).length;
  final submitted = items.where((e) => e.stage >= 2 && e.stage <= 4).length;
  final won = items.where((e) => e.stage == 5).length;
  final boxes = <(String, String)>[
    ('$total', 'Kul Bids'),
    ('$preparing', 'Taiyaari Me'),
    ('$submitted', 'Jama / Chal Rahi'),
    ('$won', 'Jeet'),
  ];
  return Container(
    margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
    decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(Brand.border))),
    child: Row(
      children: [
        for (var i = 0; i < boxes.length; i++) ...[
          if (i > 0)
            Container(width: 1, height: 40, color: const Color(Brand.border)),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 11),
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
  );
}

class _BidCard extends StatelessWidget {
  final BidEntry entry;
  final void Function(Tender)? onOpenTender;
  const _BidCard({required this.entry, this.onOpenTender});

  Color get _stageColor {
    switch (entry.stage) {
      case 5:
        return const Color(Brand.teal); // Jeet
      case 6:
        return const Color(Brand.muted); // Nahi mila
      case 0:
        return const Color(Brand.muted);
      default:
        return const Color(Brand.royal);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = entry.tender;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(Brand.border))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onOpenTender == null ? null : () => onOpenTender!(t),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(13, 11, 13, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(Brand.navy),
                          height: 1.3)),
                  const SizedBox(height: 4),
                  Text(
                    [
                      if (t.place.isNotEmpty) t.place,
                      if (t.valueInr != null) fmtInr(t.valueInr),
                      daysText(t.daysLeft),
                    ].join(' • '),
                    style:
                        const TextStyle(fontSize: 12, color: Color(Brand.muted)),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 6, 8, 10),
            child: Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                      color: _stageColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999)),
                  child: Text(bidStages[entry.stage],
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _stageColor)),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              BidWorkspaceScreen(tenderId: t.id))),
                  child: const Text('Workspace',
                      style: TextStyle(fontSize: 12)),
                ),
                TextButton(
                  onPressed: () => _changeStage(context),
                  child: const Text('Stage Badliye',
                      style: TextStyle(fontSize: 12)),
                ),
                IconButton(
                  icon: const Icon(PhosphorIconsRegular.trash,
                      size: 18, color: Color(Brand.muted)),
                  onPressed: () async {
                    await myBids.remove(t.id);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('Bid My Bids se hatayi gayi')));
                    }
                  },
                ),
              ],
            ),
          ),
          // Chhoti pipeline progress
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 0, 13, 8),
            child: Row(
              children: List.generate(7, (i) {
                final done = i <= entry.stage && entry.stage != 6;
                final lost = entry.stage == 6 && i == 6;
                return Expanded(
                  child: Container(
                    height: 4,
                    margin: EdgeInsets.only(right: i == 6 ? 0 : 3),
                    decoration: BoxDecoration(
                      color: lost
                          ? const Color(Brand.danger)
                          : done
                              ? const Color(Brand.teal)
                              : const Color(Brand.border),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                );
              }),
            ),
          ),
          // Documents ki pragati (Blueprint Screen 13/14)
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 0, 13, 12),
            child: Row(
              children: [
                const Icon(PhosphorIconsRegular.files,
                    size: 14, color: Color(Brand.muted)),
                const SizedBox(width: 6),
                Text(
                  'Documents: ${entry.docsDone}/${entry.docsTotal} taiyaar',
                  style: const TextStyle(
                      fontSize: 12, color: Color(Brand.muted)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: entry.docsProgress,
                      minHeight: 5,
                      backgroundColor: const Color(Brand.border),
                      color: const Color(Brand.teal),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _changeStage(BuildContext context) async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(14),
              child: Text('Bid kis stage par hai?',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Color(Brand.navy))),
            ),
            ...bidStages.asMap().entries.map((e) => ListTile(
                  leading: Icon(
                    e.key == entry.stage
                        ? PhosphorIconsFill.checkCircle
                        : PhosphorIconsRegular.circle,
                    color: const Color(Brand.royal),
                    size: 20,
                  ),
                  title: Text(e.value, style: const TextStyle(fontSize: 14)),
                  onTap: () => Navigator.pop(context, e.key),
                )),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (picked != null) await myBids.setStage(entry.tender.id, picked);
  }
}
