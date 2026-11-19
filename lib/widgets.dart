import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'models.dart';
import 'utils.dart';
import 'bookmarks.dart';

/// Ek tender ka card — Home, Explore, Saved teeno jagah ek jaisa.
class TenderCard extends StatelessWidget {
  final Tender tender;
  final VoidCallback onTap;
  const TenderCard({super.key, required this.tender, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = tender;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE3E6EF)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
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
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: Color(Brand.navy),
                          height: 1.3),
                    ),
                  ),
                  AnimatedBuilder(
                    animation: bookmarks,
                    builder: (_, __) => IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      icon: Icon(
                        bookmarks.contains(t.id)
                            ? PhosphorIconsFill.bookmarkSimple
                            : PhosphorIconsRegular.bookmarkSimple,
                        size: 20,
                        color: const Color(Brand.royal),
                      ),
                      onPressed: () => bookmarks.toggle(t),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                [t.org ?? '', t.place]
                    .where((e) => e.isNotEmpty)
                    .join(' • '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5, color: Color(0xFF555A6E)),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  if (t.valueInr != null) ...[
                    Text(fmtInr(t.valueInr),
                        style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF166534))),
                    const SizedBox(width: 10),
                  ],
                  if (t.emdInr != null)
                    Text('EMD ${fmtInr(t.emdInr)}',
                        style: const TextStyle(
                            fontSize: 12.5, color: Color(0xFF555A6E))),
                  const Spacer(),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Color(daysColor(t.daysLeft)).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      daysText(t.daysLeft),
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(daysColor(t.daysLeft))),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _miniChip(t.sectorLabel),
                  const SizedBox(width: 6),
                  _miniChip(t.portalShort),
                  if (t.refNo != null) ...[
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text('Ref: ${t.refNo}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 11, color: Color(0xFF8A90A6))),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniChip(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(text,
            style: const TextStyle(fontSize: 11, color: Color(0xFF475569))),
      );
}

/// Loading / error / khaali haalat ke aam roop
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
                  size: 40, color: Color(0xFF94A3B8)),
              const SizedBox(height: 12),
              Text(message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF555A6E))),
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
