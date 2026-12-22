import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:hive_ui_example/main.dart';

void main() {
  late Directory dir;
  late Box<Map<dynamic, dynamic>> customers;
  late Box<dynamic> settings;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('hive_ui_example_test_');
    Hive.init(dir.path);
    customers = await Hive.openBox<Map<dynamic, dynamic>>('customers');
    settings = await Hive.openBox<dynamic>('app_settings');
    await customers
        .put('c_1', {'id': 'c_1', 'name': 'Amr Saied', 'active': true});
    await settings.put('dark_mode', true);
  });

  tearDown(() async {
    await Hive.close();
    if (dir.existsSync()) {
      dir.deleteSync(recursive: true);
    }
  });

  testWidgets('HiveUiExampleApp renders seeded boxes cleanly', (tester) async {
    await tester.pumpWidget(
      HiveUiExampleApp(customersBox: customers, settingsBox: settings),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hive UI Studio'), findsOneWidget);
    expect(find.text('Amr Saied'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
