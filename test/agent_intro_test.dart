import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bidmitra/screens/agent_intro.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Choice screen: dono vikalp dikhte hain', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: IntroChoiceScreen()));
    await tester.pump();
    expect(find.text('Introduction Dekhiye'), findsOneWidget);
    expect(find.text('Seedha App Me Jayiye'), findsOneWidget);
  });

  testWidgets('Agent Intro (chhota): 2 sawal — rajya, phir category',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: AgentIntroScreen()));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(find.textContaining('Main hoon aapka BidMitra Agent'),
        findsOneWidget);
    expect(find.text('Chaliye, shuru karte hain'), findsOneWidget);

    await tester.tap(find.text('Chaliye, shuru karte hain'));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(find.textContaining('kis rajya se tender bharte hain'),
        findsOneWidget);
    expect(find.text('Chhattisgarh'), findsOneWidget);

    await tester.tap(find.text('Chhattisgarh'));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    // Category grid aa gaya = dusra sawal wala phase (ack bubble scroll ke
    // neeche hota hai, isliye grid se jaanchte hain)
    expect(find.text('Civil Construction'), findsOneWidget);
    expect(find.text('Electrical'), findsOneWidget);
  });
}
