import 'package:flutter/material.dart';
import '../models.dart';
import '../utils.dart';

/// Do tender ki aamne-saamne tulna (Saved se chune hue).
class CompareScreen extends StatelessWidget {
  final Tender a;
  final Tender b;
  const CompareScreen({super.key, required this.a, required this.b});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: AppBar(
        backgroundColor: const Color(Brand.navy),
        foregroundColor: Colors.white,
        title: const Text('Tender Tulna',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Container(
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(Brand.cardRadius),
                border: Border.all(color: const Color(Brand.border))),
            child: Column(
              children: [
                _row('Tender', a.title, b.title, bold: true),
                _row('Vibhaag', a.org ?? '—', b.org ?? '—'),
                _row('Value', fmtInrFull(a.valueInr), fmtInrFull(b.valueInr),
                    bold: true),
                _row('EMD', fmtInrFull(a.emdInr), fmtInrFull(b.emdInr)),
                _row('Band Hone Ki Tithi', fmtDate(a.closingAt),
                    fmtDate(b.closingAt),
                    bold: true),
                _row('Bache Din', daysText(a.daysLeft), daysText(b.daysLeft)),
                _row('Prakashit', fmtDate(a.publishedAt), fmtDate(b.publishedAt)),
                _row('Rajya', a.state ?? '—', b.state ?? '—'),
                _row('Jila', a.district ?? '—', b.district ?? '—'),
                _row('Category', a.sectorLabel, b.sectorLabel),
                _row('Portal', a.portalName, b.portalName),
                _row('Ref No.', a.refNo ?? '—', b.refNo ?? '—', last: true),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Salah: pehle band hone wale tender ko pehle taiyaar kijiye, aur EMD ki raashi pehle se taiyaar rakhiye.',
            style: TextStyle(fontSize: 12, color: Color(Brand.muted)),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String va, String vb,
      {bool bold = false, bool last = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: Color(Brand.border))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 86,
            child: Text(label,
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(Brand.muted))),
          ),
          Expanded(
            child: Text(va,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                    color: const Color(Brand.navy))),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(vb,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                    color: const Color(Brand.navy))),
          ),
        ],
      ),
    );
  }
}
