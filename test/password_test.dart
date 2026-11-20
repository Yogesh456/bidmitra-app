import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bidmitra/screens/login.dart';

void main() {
  testWidgets('Password screen: niyam checklist aur button ki sthiti',
      (tester) async {
    await tester.pumpWidget(
        const MaterialApp(home: PasswordSetScreen(token: 'test-token')));
    expect(find.text('Apna password banaiye'), findsOneWidget);
    expect(find.text('Kam se kam 8 akshar'), findsWidgets);
    expect(find.text('1 bada akshar (A-Z)'), findsOneWidget);
    expect(find.text('1 number (0-9)'), findsOneWidget);

    ElevatedButton saveBtn() =>
        tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(saveBtn().onPressed, isNull,
        reason: 'khaali password par button band rahe');

    await tester.enterText(
        find.widgetWithText(TextField, 'Kam se kam 8 akshar'), 'abcdefg1');
    await tester.pump();
    expect(saveBtn().onPressed, isNull,
        reason: 'bada akshar na ho to button band rahe');

    await tester.enterText(
        find.widgetWithText(TextField, 'Kam se kam 8 akshar'), 'Abcdefg1');
    await tester.enterText(
        find.widgetWithText(TextField, 'Wahi password phir se'), 'Abcdefg1');
    await tester.pump();
    expect(saveBtn().onPressed, isNotNull,
        reason: 'saare niyam poore hon to button khule');
  });

  testWidgets('Login screen: Password se Login vikalp dikhe', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    expect(find.text('Password se Login'), findsOneWidget);
    await tester.tap(find.text('Password se Login'));
    await tester.pump();
    expect(find.text('Apna password daliye'), findsOneWidget);
  });
}
