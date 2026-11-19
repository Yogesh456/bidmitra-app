import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bidmitra/models.dart';
import 'package:bidmitra/widgets.dart';
import 'package:bidmitra/screens/details.dart';

void main() {
  test('Locked tender parse — sirf naam, baaki band', () {
    final t = Tender.fromJson({
      'id': 'x:1',
      'title': 'Road Construction Work',
      'locked': true,
      'valueInr': null,
      'org': null,
      'closingAt': null,
    });
    expect(t.locked, isTrue);
    expect(t.title, 'Road Construction Work');
    expect(t.valueInr, isNull);
    expect(t.org, isNull);
  });

  test('Poora tender parse — locked false', () {
    final t = Tender.fromJson({
      'id': 'x:2',
      'title': 'Full Tender',
      'valueInr': 500000,
    });
    expect(t.locked, isFalse);
    expect(t.valueInr, 500000);
  });

  testWidgets('Locked card — naam dikhe, login sandesh dikhe', (tester) async {
    final t = Tender.fromJson({
      'id': 'x:3',
      'title': 'Locked Tender Title',
      'locked': true,
    });
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: TenderCard(tender: t, onTap: () {}))));
    await tester.pump();
    expect(find.text('Locked Tender Title'), findsOneWidget);
    expect(find.text('Poori details ke liye login kijiye'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Locked details page — CTA dikhe, portal button na dikhe',
      (tester) async {
    final t = Tender.fromJson({
      'id': 'x:4',
      'title': 'Band Tender',
      'locked': true,
    });
    await tester.pumpWidget(
        MaterialApp(home: TenderDetailsScreen(tender: t)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Band Tender'), findsOneWidget);
    expect(find.text('Details band hain'), findsOneWidget);
    expect(find.text('Login Kijiye'), findsOneWidget);
    expect(find.text('Sarkari Portal Par Dekhiye'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
