import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bidmitra/models.dart';
import 'package:bidmitra/screens/details.dart';

void main() {
  testWidgets('Tender Details page poora khule — blank na ho',
      (tester) async {
    final t = Tender(
      id: 'test:1',
      title: 'Supply of Desktop Computers and Printers',
      refNo: 'TEST/2026/001',
      org: 'School Education Department',
      state: 'Chhattisgarh',
      district: 'Raipur',
      sector: 'supply',
      sectorLabel: 'Supply / Kharid',
      portal: 'gem',
      portalName: 'GeM BidPlus',
      portalShort: 'GeM',
      portalUrl: 'https://bidplus.gem.gov.in/all-bids',
      valueInr: 2450000,
      emdInr: 49000,
      publishedAt: DateTime(2026, 11, 19),
      closingAt: DateTime(2026, 11, 30),
      daysLeft: 11,
      firstSeenAt: DateTime(2026, 11, 19),
    );
    await tester.pumpWidget(
        MaterialApp(home: TenderDetailsScreen(tender: t)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Asli details dikhne chahiye (header + Overview tab dono me aate hain)
    expect(find.text('Supply of Desktop Computers and Printers'),
        findsOneWidget);
    expect(find.text('30 Nov 2026'), findsWidgets);
    expect(find.text('₹24,50,000'), findsWidgets);
    // Blueprint Screen 07 — 8 tabs hone chahiye
    for (final tab in [
      'Overview',
      'Eligibility',
      'Documents',
      'Dates',
      'Corrigendum',
      'Results',
      'Contact',
      'Similar',
    ]) {
      expect(find.text(tab), findsOneWidget, reason: 'Tab gayab: $tab');
    }
    // v2 design: Portal button neeche sthayi (sticky) bar me hai — bina scroll ke dikhe
    expect(find.text('Portal Par Kholo'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);
    expect(find.text('My Bids'), findsOneWidget);
    // Koi build error nahi hona chahiye
    expect(tester.takeException(), isNull);
  });
}
