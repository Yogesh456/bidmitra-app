import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bidmitra/main.dart';
import 'package:bidmitra/screens/plans.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Onboarding: pehli screen dikhti hai, Skip maujood hai',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: OnboardingScreen()));
    await tester.pump();
    expect(find.text('Saare Sarkari Tender, Ek Jagah'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('Aage Badhiye'), findsOneWidget);
  });

  testWidgets('Plans: Free vs Paid tulna table dikhti hai', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: PlansScreen()));
    await tester.pump();
    // Table neeche hai — scroll karke drishya me lao (ListView lazy build)
    await tester.scrollUntilVisible(
        find.text('Free vs Paid — Saaf Antar'), 300);
    expect(find.text('Free vs Paid — Saaf Antar'), findsOneWidget);
    expect(find.text('Poori details — value, EMD, tithiyan'), findsOneWidget);
  });
}
