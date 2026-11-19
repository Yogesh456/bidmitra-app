import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../models.dart';
import '../utils.dart';
import '../widgets.dart';
import '../bookmarks.dart';

class SavedScreen extends StatelessWidget {
  final void Function(Tender) onOpenTender;
  const SavedScreen({super.key, required this.onOpenTender});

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
      ),
      body: AnimatedBuilder(
        animation: bookmarks,
        builder: (_, __) {
          final items = bookmarks.all;
          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(30),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(PhosphorIconsRegular.bookmarkSimple,
                        size: 42, color: Color(0xFF94A3B8)),
                    SizedBox(height: 12),
                    Text(
                      'Abhi koi tender save nahi hai.\nKisi tender par bookmark dabakar yahan save kijiye.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF555A6E), height: 1.5),
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView.builder(
            itemCount: items.length,
            itemBuilder: (_, i) => TenderCard(
                tender: items[i], onTap: () => onOpenTender(items[i])),
          );
        },
      ),
    );
  }
}
