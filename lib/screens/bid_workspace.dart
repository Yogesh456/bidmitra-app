import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../bids.dart';
import '../utils.dart';
import 'support.dart';

/// Blueprint Screen 14 — Individual Bid Workspace:
/// stage, document checklist (% ke saath), note, deadline, support pravesh.
class BidWorkspaceScreen extends StatefulWidget {
  final String tenderId;
  const BidWorkspaceScreen({super.key, required this.tenderId});

  @override
  State<BidWorkspaceScreen> createState() => _BidWorkspaceScreenState();
}

class _BidWorkspaceScreenState extends State<BidWorkspaceScreen> {
  final _noteCtrl = TextEditingController();
  bool _noteInit = false;

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: AppBar(
        backgroundColor: const Color(Brand.navy),
        foregroundColor: Colors.white,
        title: const Text('Bid Workspace',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
        elevation: 0,
      ),
      body: AnimatedBuilder(
        animation: myBids,
        builder: (_, __) {
          final e = myBids.entryFor(widget.tenderId);
          if (e == null) {
            return const Center(
              child: Text('Ye bid ab My Bids me nahi hai.',
                  style: TextStyle(color: Color(Brand.secondary))),
            );
          }
          if (!_noteInit) {
            _noteCtrl.text = e.note;
            _noteInit = true;
          }
          final t = e.tender;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(t.title,
                  style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Color(Brand.navy),
                      height: 1.35)),
              const SizedBox(height: 4),
              Text(
                [
                  if (t.place.isNotEmpty) t.place,
                  if (t.valueInr != null) fmtInrFull(t.valueInr),
                  daysText(t.daysLeft),
                ].join(' • '),
                style: const TextStyle(fontSize: 12, color: Color(Brand.muted)),
              ),
              const SizedBox(height: 16),
              _stageCard(e),
              const SizedBox(height: 12),
              _docsCard(e),
              const SizedBox(height: 12),
              _noteCard(e),
              const SizedBox(height: 12),
              InkWell(
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const SupportScreen())),
                borderRadius: BorderRadius.circular(Brand.cardRadius),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: const Color(Brand.tint),
                      borderRadius: BorderRadius.circular(Brand.cardRadius)),
                  child: const Row(
                    children: [
                      Icon(PhosphorIconsRegular.headset,
                          size: 22, color: Color(Brand.royal)),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Is bid ke liye Tender Support — documents, technical ya financial bid ki taiyaari me madad lijiye.',
                          style: TextStyle(
                              fontSize: 13,
                              height: 1.45,
                              color: Color(Brand.navy)),
                        ),
                      ),
                      Icon(PhosphorIconsRegular.caretRight,
                          size: 16, color: Color(Brand.royal)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          );
        },
      ),
    );
  }

  Widget _stageCard(BidEntry e) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(Brand.cardRadius),
          border: Border.all(color: const Color(Brand.border))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Bid Stage',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(Brand.navy))),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < bidStages.length; i++)
                ChoiceChip(
                  label: Text(bidStages[i]),
                  selected: e.stage == i,
                  selectedColor: const Color(Brand.royal),
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(
                      fontSize: 13,
                      color: e.stage == i
                          ? Colors.white
                          : const Color(Brand.navy),
                      fontWeight:
                          e.stage == i ? FontWeight.w700 : FontWeight.w500),
                  side: const BorderSide(color: Color(Brand.border)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999)),
                  onSelected: (_) => myBids.setStage(e.tender.id, i),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _docsCard(BidEntry e) {
    final pct = (e.docsProgress * 100).round();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(Brand.cardRadius),
          border: Border.all(color: const Color(Brand.border))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Document Checklist',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(Brand.navy))),
              const Spacer(),
              Text('${e.docsDone}/${e.docsTotal} • $pct%',
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(Brand.royal))),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: e.docsProgress,
              minHeight: 7,
              backgroundColor: const Color(Brand.border),
              color: const Color(Brand.teal),
            ),
          ),
          const SizedBox(height: 8),
          for (final d in bidDocChecklist)
            CheckboxListTile(
              value: e.docs[d] == true,
              onChanged: (v) => myBids.setDoc(e.tender.id, d, v ?? false),
              title: Text(d, style: const TextStyle(fontSize: 13)),
              controlAffinity: ListTileControlAffinity.leading,
              dense: true,
              contentPadding: EdgeInsets.zero,
              activeColor: const Color(Brand.teal),
            ),
          const Text(
            'Jo document taiyaar ho jaye, us par nishan lagate jaiye. Asli soochi tender ke NIT ke hisaab se badal sakti hai.',
            style: TextStyle(fontSize: 12, color: Color(Brand.muted)),
          ),
        ],
      ),
    );
  }

  Widget _noteCard(BidEntry e) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(Brand.cardRadius),
          border: Border.all(color: const Color(Brand.border))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Meri Note',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(Brand.navy))),
          const SizedBox(height: 10),
          TextField(
            controller: _noteCtrl,
            maxLines: 3,
            style: const TextStyle(fontSize: 13),
            decoration: InputDecoration(
              hintText: 'Is bid ke baare me apni note likhiye…',
              hintStyle:
                  const TextStyle(fontSize: 13, color: Color(Brand.muted)),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(Brand.buttonRadius),
                  borderSide: const BorderSide(color: Color(Brand.border))),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(Brand.buttonRadius),
                  borderSide: const BorderSide(color: Color(Brand.border))),
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton(
              onPressed: () async {
                await myBids.setNote(e.tender.id, _noteCtrl.text.trim());
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Note save ho gayi')));
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(Brand.royal),
                foregroundColor: Colors.white,
                elevation: 0,
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(Brand.buttonRadius)),
              ),
              child: const Text('Save Kijiye',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            ),
          ),
        ],
      ),
    );
  }
}
