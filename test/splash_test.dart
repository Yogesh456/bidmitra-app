import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bidmitra/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Splash: saamagri screen ke beech me hai (upar chipki nahi)',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
    await tester.pump(const Duration(milliseconds: 1200));

    final name = tester.getCenter(find.text('BidMitra'));
    // Aadhar: screen 390x844, beech = (195, 422). Naam column ke upari
    // hisse me hota hai (neeche tagline/chips/progress), isliye dy par
    // 70 ki chhoot — purani kharab layout me ye ~150 door tha.
    expect((name.dx - 195).abs(), lessThan(3));
    expect((name.dy - 422).abs(), lessThan(70));

    // Routing timer ko flush karo taaki pending-timer shikayat na aaye
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
  });
}
