import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bidmitra/bids.dart';
import 'package:bidmitra/models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('My Bids store: jodna, stage badalna, hatana', () async {
    SharedPreferences.setMockInitialValues({});
    final store = MyBids();
    await store.load();
    final t = Tender(
      id: 'x:1',
      title: 'Test Tender',
      state: 'Chhattisgarh',
      sector: 'works',
      sectorLabel: 'Nirman',
      portal: 'gem',
      portalName: 'GeM',
      portalShort: 'GeM',
      portalUrl: 'https://example.com',
    );
    await store.add(t);
    expect(store.contains('x:1'), isTrue);
    expect(store.count, 1);
    await store.setStage('x:1', 2);
    expect(store.entryFor('x:1')!.stage, 2);
    expect(bidStages[2], 'Bid Jama Kar Di');
    await store.remove('x:1');
    expect(store.contains('x:1'), isFalse);
  });
}
