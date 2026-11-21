import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'models.dart';
import 'utils.dart';
import 'bookmarks.dart';
import 'session.dart';
import 'screens/login.dart';

/// Feature ke liye login ki deewaar — guest ho to pehle login screen khulegi.
/// Login ho jaye to true, warna false.
Future<bool> requireLogin(BuildContext context) async {
  if (session.isLoggedIn) return true;
  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Is feature ke liye pehle login kijiye.')));
  final r = await Navigator.push<bool>(
      context, MaterialPageRoute(builder: (_) => const LoginScreen()));
  return r == true && session.isLoggedIn;
}

/// Poore tab/screen ke liye login gate — guest ko feature ki jagah ye dikhega.
class LoginGateView extends StatelessWidget {
  final String feature;
  const LoginGateView({super.key, required this.feature});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(PhosphorIconsRegular.lock,
                size: 42, color: Color(Brand.muted)),
            const SizedBox(height: 12),
            Text(
              '$feature ke liye login zaroori hai.\nLogin karke aap ye feature istemal kar sakte hain.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(Brand.secondary), height: 1.5),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const LoginScreen())),
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(Brand.royal),
                  foregroundColor: Colors.white),
              child: const Text('Login Kijiye'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Band details ki dhundhli jhalak — asli data server se aata hi nahi,
/// ye sirf aakar ki salatein (bars) hain jinpar blur laga hai.
class BlurredBars extends StatelessWidget {
  const BlurredBars({super.key});

  Widget _bar(double w) => Container(
        width: w,
        height: 11,
        decoration: BoxDecoration(
            color: const Color(0xFFCBD5E1),
            borderRadius: BorderRadius.circular(6)),
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 4.5, sigmaY: 4.5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [_bar(120), const SizedBox(width: 10), _bar(70)]),
            const SizedBox(height: 9),
            Row(children: [_bar(80), const SizedBox(width: 10), _bar(140)]),
          ],
        ),
      ),
    );
  }
}

/// Band tender ke neeche ki chhoti soochna — guest ko login, free ko plan.
class LockHint extends StatelessWidget {
  const LockHint({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: session,
      builder: (_, __) => Row(
        children: [
          const Icon(PhosphorIconsRegular.lock,
              size: 14, color: Color(Brand.royal)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              session.isLoggedIn
                  ? 'Poori details ke liye plan lijiye'
                  : 'Poori details ke liye login kijiye',
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(Brand.royal)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ek tender ka card — Home, Explore, Saved teeno jagah ek jaisa.
class TenderCard extends StatelessWidget {
  final Tender tender;
  final VoidCallback onTap;
  const TenderCard({super.key, required this.tender, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = tender;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Brand.cardRadius),
        side: const BorderSide(color: Color(Brand.border)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(Brand.cardRadius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      t.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(Brand.navy),
                          height: 1.3),
                    ),
                  ),
                  AnimatedBuilder(
                    animation: bookmarks,
                    builder: (_, __) => SizedBox(
                      width: 40,
                      height: 40,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        icon: Icon(
                          bookmarks.contains(t.id)
                              ? PhosphorIconsFill.bookmarkSimple
                              : PhosphorIconsRegular.bookmarkSimple,
                          size: 20,
                          color: const Color(Brand.royal),
                        ),
                        onPressed: () async {
                          if (!await requireLogin(context)) return;
                          bookmarks.toggle(t);
                        },
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              if (t.locked) ...[
                const BlurredBars(),
                const SizedBox(height: 10),
                const LockHint(),
              ] else ...[
                Text(
                  [t.org ?? '', t.place]
                      .where((e) => e.isNotEmpty)
                      .join(' • '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 12, color: Color(Brand.muted)),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        t.valueInr != null ? fmtInrFull(t.valueInr) : 'Rakam —',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(Brand.navy)),
                      ),
                    ),
                    Text(
                      t.closingAt != null
                          ? 'Band: ${fmtDateShort(t.closingAt)}'
                          : daysText(t.daysLeft),
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: (t.daysLeft != null && t.daysLeft! <= 7)
                              ? FontWeight.w700
                              : FontWeight.w400,
                          color: Color((t.daysLeft != null && t.daysLeft! <= 7)
                              ? daysColor(t.daysLeft)
                              : Brand.secondary)),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Loading / error / khaali haalat ke aam roop
/// Tender card ki jagah dikhne wala skeleton — data load hote samay
/// halki si chamak (pulse) ke saath khaali card ka aakaar dikhata hai.
class SkeletonTenderCard extends StatefulWidget {
  const SkeletonTenderCard({super.key});
  @override
  State<SkeletonTenderCard> createState() => _SkeletonTenderCardState();
}

class _SkeletonTenderCardState extends State<SkeletonTenderCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ac;
  @override
  void initState() {
    super.initState();
    _ac = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ac.dispose();
    super.dispose();
  }

  Widget _bar(double w, double h) => Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
            color: const Color(0xFFDDE3EC),
            borderRadius: BorderRadius.circular(4)),
      );

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.55, end: 1).animate(_ac),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(Brand.cardRadius),
            border: Border.all(color: const Color(Brand.border))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              _bar(64, 12),
              const SizedBox(width: 8),
              _bar(44, 12),
            ]),
            const SizedBox(height: 12),
            _bar(double.infinity, 14),
            const SizedBox(height: 8),
            _bar(220, 14),
            const SizedBox(height: 12),
            Row(children: [
              _bar(90, 12),
              const SizedBox(width: 12),
              _bar(70, 12),
            ]),
          ],
        ),
      ),
    );
  }
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});
  @override
  Widget build(BuildContext context) => const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(color: Color(Brand.royal)),
        ),
      );
}

class ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const ErrorView({super.key, required this.message, required this.onRetry});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(PhosphorIconsRegular.cloudSlash,
                  size: 40, color: Color(Brand.muted)),
              const SizedBox(height: 12),
              Text(message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(Brand.secondary))),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: onRetry,
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(Brand.royal),
                    foregroundColor: Colors.white),
                child: const Text('Dobara koshish kijiye'),
              ),
            ],
          ),
        ),
      );
}
