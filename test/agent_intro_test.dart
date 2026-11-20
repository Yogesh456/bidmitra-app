import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bidmitra/screens/agent_intro.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Agent Intro: pehli baat + shuru button, phir rajya sawal',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: AgentIntroScreen()));
    // Typing delays (400 + 900 + 350ms) aage badhao
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(find.textContaining('Main hoon aapka BidMitra Agent'),
        findsOneWidget);
    expect(find.text('Chaliye, shuru karte hain'), findsOneWidget);

    await tester.tap(find.text('Chaliye, shuru karte hain'));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(find.textContaining('kis rajya se tender bharte hain'),
        findsOneWidget);
    // Rajya chips (fallback soochi se)
    expect(find.text('Chhattisgarh'), findsOneWidget);
  });
}
