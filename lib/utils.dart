import 'package:intl/intl.dart';

// Brand rang — Penpot v2 Design System (9 token, iske bahar koi rang nahi)
// Type scale: 20 / 17 / 15 / 13 / 12 — iske bahar koi size nahi
// Radius: card 12, button 10, chip pill · Spacing: 8/16/24, screen kinara 16
class Brand {
  static const navy = 0xFF101E3B; // heading / header / mukhya text
  static const royal = 0xFF3264D9; // sirf primary action + active state
  static const teal = 0xFF159E92; // sirf safalta ke sanket
  static const bg = 0xFFF3F5F9; // app background
  static const border = 0xFFE3E6EF; // ekmatra border rang
  static const secondary = 0xFF555A6E; // dusre darje ka text (contrast 6.83)
  static const muted = 0xFF64748B; // sabse halka text rang (contrast 4.76)
  static const tint = 0xFFEFF6FF; // royal ka halka tint — info card
  static const danger = 0xFFDC2626; // chetaavni / aakhri din
  static const cardRadius = 12.0;
  static const buttonRadius = 10.0;
}

final _inrPlain = NumberFormat('#,##,##0', 'en_IN');

/// ₹ ko app ke hisaab se chhota roop: 1.20 Cr / 24.50 L / 49,000
String fmtInr(int? v) {
  if (v == null || v <= 0) return '—';
  if (v >= 10000000) {
    final cr = v / 10000000;
    return '₹${cr.toStringAsFixed(cr >= 100 ? 0 : 2)} Cr';
  }
  if (v >= 100000) {
    final l = v / 100000;
    return '₹${l.toStringAsFixed(l >= 100 ? 0 : 2)} L';
  }
  return '₹${_inrPlain.format(v)}';
}

/// Poora ₹ (details screen ke liye): ₹24,50,000
String fmtInrFull(int? v) {
  if (v == null || v <= 0) return '—';
  return '₹${_inrPlain.format(v)}';
}

final _dateFmt = DateFormat('dd MMM yyyy', 'en_IN');
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
];
String fmtDate(DateTime? d) {
  if (d == null) return '—';
  final l = d.toLocal();
  try {
    return _dateFmt.format(l);
  } catch (_) {
    // Locale data kabhi uplabdh na ho to bhi page blank na ho — haath se banao
    return '${l.day} ${_months[l.month - 1]} ${l.year}';
  }
}

/// Chhoti tarikh (card ke liye): 30 Nov
String fmtDateShort(DateTime? d) {
  if (d == null) return '—';
  final l = d.toLocal();
  return '${l.day} ${_months[l.month - 1]}';
}

/// Bharatiya grouping wali poori sankhya (stats ke liye): 15,083 / 1,00,000
String fmtCount(int v) => _inrPlain.format(v);

/// daysLeft ke hisaab se chip ka rang: 0xFF... ARGB int
int daysColor(int? days) {
  if (days == null) return 0xFF64748B;
  if (days <= 3) return 0xFFDC2626; // laal — bahut jaldi band
  if (days <= 7) return 0xFFB45309; // narangi
  return Brand.teal;
}

String daysText(int? days) {
  if (days == null) return 'Tithi nahi mili';
  if (days < 0) return 'Band ho gaya';
  if (days == 0) return 'Aaj aakhri din';
  if (days == 1) return '1 din bacha';
  return '$days din bache';
}
