import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:hive_ui/hive_ui.dart';

/// Example domain model showing standard `toJson` / `fromJson` integration.
class Customer {
  const Customer({
    required this.id,
    required this.name,
    required this.email,
    required this.active,
    required this.balance,
    required this.tags,
    required this.metadata,
  });

  final String id;
  final String name;
  final String email;
  final bool active;
  final double balance;
  final List<String> tags;
  final Map<String, dynamic> metadata;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'email': email,
        'active': active,
        'balance': balance,
        'tags': tags,
        'metadata': metadata,
      };

  factory Customer.fromJson(dynamic json) {
    final map = Map<String, dynamic>.from(json as Map);
    return Customer(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      email: map['email']?.toString() ?? '',
      active: map['active'] == true,
      balance: (map['balance'] as num?)?.toDouble() ?? 0.0,
      tags: (map['tags'] as List? ?? const <dynamic>[])
          .map((e) => e.toString())
          .toList(),
      metadata: Map<String, dynamic>.from(
        map['metadata'] as Map? ?? const <String, dynamic>{},
      ),
    );
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();

  final customersBox = await Hive.openBox<Map<dynamic, dynamic>>('customers');
  final settingsBox = await Hive.openBox<dynamic>('app_settings');

  if (customersBox.isEmpty) {
    await customersBox.putAll(<String, Map<String, dynamic>>{
      'c_101': const Customer(
        id: 'c_101',
        name: 'Amr Saied',
        email: 'amr@appsgateway.website',
        active: true,
        balance: 2450.75,
        tags: ['founder', 'pro'],
        metadata: {'plan': 'enterprise', 'region': 'EG'},
      ).toJson(),
      'c_102': const Customer(
        id: 'c_102',
        name: 'Nadia Hassan',
        email: 'nadia@example.com',
        active: true,
        balance: 890.00,
        tags: ['beta'],
        metadata: {'plan': 'starter', 'region': 'AE'},
      ).toJson(),
      'c_103': const Customer(
        id: 'c_103',
        name: 'Omar Khaled',
        email: 'omar@example.com',
        active: false,
        balance: 120.50,
        tags: ['trial'],
        metadata: {'plan': 'free', 'region': 'SA'},
      ).toJson(),
    });
  }

  if (settingsBox.isEmpty) {
    await settingsBox.putAll(<String, dynamic>{
      'theme_mode': 'dark',
      'sync_interval_sec': 30,
      'telemetry_enabled': false,
      'last_sync_at': DateTime(2026, 12, 22, 18, 30),
    });
  }

  runApp(
    HiveUiExampleApp(
      customersBox: customersBox,
      settingsBox: settingsBox,
    ),
  );
}

/// Root example application launching [HiveBoxesView].
class HiveUiExampleApp extends StatelessWidget {
  const HiveUiExampleApp({
    super.key,
    required this.customersBox,
    required this.settingsBox,
  });

  final Box<Map<dynamic, dynamic>> customersBox;
  final Box<dynamic> settingsBox;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hive UI Example',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light(useMaterial3: true),
      darkTheme: ThemeData.dark(useMaterial3: true),
      home: HiveBoxesView(
        title: 'Hive UI Studio',
        boxes: [
          HiveUiBox.fromBox(
            customersBox,
            fromJson: (json) => Customer.fromJson(json).toJson(),
          ),
          HiveUiBox.fromBox(settingsBox),
        ],
        onError: (message) => debugPrint('Hive UI error: $message'),
      ),
    );
  }
}
