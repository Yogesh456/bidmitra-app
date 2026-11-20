import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bidmitra/screens/profile.dart';

void main() {
  testWidgets('Bina login Profile — sirf login/signup, menu nahi',
      (tester) async {
    await tester.pumpWidget(
        MaterialApp(home: ProfileScreen(onOpenTender: (_) {})));
    await tester.pump();

    // Login aur Sign Up ke button dikhne chahiye
    expect(find.text('Login Kijiye'), findsOneWidget);
    expect(find.text('Naya Account Banaiye (Sign Up)'), findsOneWidget);
    // Koi menu option nahi dikhna chahiye
    expect(find.text('My Bids'), findsNothing);
    expect(find.text('Document Vault'), findsNothing);
    expect(find.text('Business Profile'), findsNothing);
    expect(find.text('Expert Support'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
