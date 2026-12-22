import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:hive_ui/boxes_view.dart' as legacy;
import 'package:hive_ui/hive_ui.dart';
import 'package:hive_ui/src/core/hive_entry.dart';
import 'package:hive_ui/src/core/hive_ui_controller.dart';

class _UserModel {
  const _UserModel({
    required this.id,
    required this.name,
    required this.active,
    required this.score,
    required this.meta,
  });

  final String id;
  final String name;
  final bool active;
  final double score;
  final Map<String, dynamic> meta;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'active': active,
        'score': score,
        'meta': meta,
      };

  factory _UserModel.fromJson(dynamic json) {
    final map = Map<String, dynamic>.from(json as Map);
    return _UserModel(
      id: map['id'].toString(),
      name: map['name'].toString(),
      active: map['active'] == true,
      score: (map['score'] as num?)?.toDouble() ?? 0,
      meta: Map<String, dynamic>.from(map['meta'] as Map? ?? const {}),
    );
  }
}

class _UserAdapter extends TypeAdapter<_UserModel> {
  @override
  final int typeId = 77;

  @override
  _UserModel read(BinaryReader reader) {
    return _UserModel.fromJson(Map<String, dynamic>.from(reader.readMap()));
  }

  @override
  void write(BinaryWriter writer, _UserModel obj) {
    writer.writeMap(obj.toJson());
  }
}

class _OpaqueModel {
  const _OpaqueModel(this.label);
  final String label;

  @override
  String toString() => 'OpaqueModel($label)';
}

class _FakeHiveCeEvent {
  const _FakeHiveCeEvent(this.key, this.value, this.deleted);
  final dynamic key;
  final dynamic value;
  final bool deleted;
}

/// Simulates a `package:hive_ce` `Box` (does NOT implement `package:hive`'s Box).
class _FakeHiveCeBox {
  _FakeHiveCeBox(this.name);

  final String name;
  bool isOpen = true;
  final Map<dynamic, dynamic> _data = <dynamic, dynamic>{};
  int _nextAutoKey = 0;
  final StreamController<_FakeHiveCeEvent> _controller =
      StreamController<_FakeHiveCeEvent>.broadcast();

  int get length => _data.length;
  Iterable<dynamic> get keys => _data.keys;
  dynamic get(dynamic key) => _data[key];

  Future<void> put(dynamic key, dynamic value) async {
    _data[key] = value;
    _controller.add(_FakeHiveCeEvent(key, value, false));
  }

  Future<int> add(dynamic value) async {
    final k = _nextAutoKey++;
    _data[k] = value;
    _controller.add(_FakeHiveCeEvent(k, value, false));
    return k;
  }

  Future<void> delete(dynamic key) async {
    _data.remove(key);
    _controller.add(_FakeHiveCeEvent(key, null, true));
  }

  Future<int> clear() async {
    final count = _data.length;
    _data.clear();
    _controller.add(const _FakeHiveCeEvent(null, null, true));
    return count;
  }

  Stream<_FakeHiveCeEvent> watch() => _controller.stream;

  void dispose() => _controller.close();
}

void main() {
  late Directory tempDir;
  late Box<_UserModel> usersBox;
  late Box<dynamic> primitivesBox;
  late Box<dynamic> emptyBox;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('hive_ui_v2_tests_');
    Hive.init(tempDir.path);
    if (!Hive.isAdapterRegistered(77)) {
      Hive.registerAdapter(_UserAdapter());
    }
  });

  setUp(() async {
    usersBox = await Hive.openBox<_UserModel>('users');
    primitivesBox = await Hive.openBox<dynamic>('settings');
    emptyBox = await Hive.openBox<dynamic>('empty_box');
    await usersBox.clear();
    await primitivesBox.clear();
    await emptyBox.clear();

    await usersBox.put(
      'u_1',
      const _UserModel(
        id: 'u_1',
        name: 'Amr Saied',
        active: true,
        score: 98.5,
        meta: {
          'role': 'admin',
          'tags': ['flutter', 'hive']
        },
      ),
    );
    await usersBox.put(
      'u_2',
      const _UserModel(
        id: 'u_2',
        name: 'Nadia Hassan',
        active: false,
        score: 74.0,
        meta: {
          'role': 'editor',
          'tags': ['design']
        },
      ),
    );
    await usersBox.put(
      'u_3',
      const _UserModel(
        id: 'u_3',
        name: 'Omar Khaled',
        active: true,
        score: 86.25,
        meta: {
          'role': 'viewer',
          'tags': ['qa']
        },
      ),
    );

    await primitivesBox.put('theme', 'dark');
    await primitivesBox.put('retries', 3);
    await primitivesBox.put('enabled', true);
    await primitivesBox.put('updated_at', DateTime(2026, 12, 22, 10, 30));
    await primitivesBox.put('nullable', null);
  });

  tearDown(() async {
    if (usersBox.isOpen) await usersBox.close();
    if (primitivesBox.isOpen) await primitivesBox.close();
    if (emptyBox.isOpen) await emptyBox.close();
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  group('HiveEntrySerializer', () {
    test(
        'handles models, nested maps/lists, dates, primitives, and fallback objects',
        () {
      final structured = HiveEntrySerializer.fromRaw(
        key: 'k1',
        rawValue: const _UserModel(
          id: '1',
          name: 'Ada',
          active: true,
          score: 100,
          meta: {
            'nested': [1, 2, 3]
          },
        ),
      );
      expect(structured.isStructuredObject, isTrue);
      expect(structured.isFallbackString, isFalse);
      expect(structured.fields['name'], 'Ada');
      expect((structured.fields['meta'] as Map)['nested'], [1, 2, 3]);

      final opaque = HiveEntrySerializer.fromRaw(
        key: 'k2',
        rawValue: const _OpaqueModel('custom'),
      );
      expect(opaque.isStructuredObject, isFalse);
      expect(opaque.isFallbackString, isTrue);
      expect(opaque.fields['value'], 'OpaqueModel(custom)');

      final formatted = HiveEntrySerializer.formatDateTime(
        DateTime(2026, 12, 22, 9, 5, 7),
        pattern: 'yyyy-MM-dd HH:mm:ss',
      );
      expect(formatted, '2026-12-22 09:05:07');
    });
  });

  group('Hive CE & CustomHiveUiBox adapters', () {
    test(
        'HiveUiBox.fromBox wraps duck-typed hive_ce boxes with CRUD and live watch',
        () async {
      final ceBox = _FakeHiveCeBox('ce_sessions');
      await ceBox.put('s_1', {'user': 'Amr', 'active': true});
      await ceBox.put('s_2', {'user': 'Sara', 'active': false});

      final adapter = HiveUiBox.fromBox(ceBox);
      expect(adapter.name, 'ce_sessions');
      expect(adapter.isOpen, isTrue);
      expect(adapter.length, 2);

      final controller = HiveUiController(
        boxes: [adapter],
        liveWatch: true,
        initialDensity: HiveUiDensity.comfortable,
      );
      expect(controller.allEntries.length, 2);

      // Add without requiring an "id" field.
      final added = await controller.saveEntry(
        key: 's_3',
        value: {'user': 'Laila', 'active': true},
      );
      expect(added, isTrue);
      expect(ceBox.length, 3);

      // Multi-delete by exact keys (never index-shifting!).
      final deleted = await controller.deleteKeys(['s_1', 's_3']);
      expect(deleted, 2);
      expect(ceBox.keys.toList(), ['s_2']);

      // Live watch picks up external writes.
      await ceBox.put('s_4', {'user': 'Tarek', 'active': true});
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(controller.allEntries.any((e) => e.key == 's_4'), isTrue);

      controller.dispose();
      ceBox.dispose();
    });

    test('HiveUiBox.custom supports explicit typed storage callbacks',
        () async {
      final store = <dynamic, dynamic>{'a': 1, 'b': 2};
      final custom = HiveUiBox.custom(
        name: 'custom_store',
        isOpen: () => true,
        keys: () => store.keys,
        get: (k) => store[k],
        put: (k, v) async => store[k] = v,
        add: (v) async {
          final k = store.length;
          store[k] = v;
          return k;
        },
        delete: (k) async => store.remove(k),
        clear: () async {
          final n = store.length;
          store.clear();
          return n;
        },
      );

      expect(custom.length, 2);
      await custom.put('c', 3);
      expect(custom.get('c'), 3);
      await custom.delete('a');
      expect(custom.keys.toList(), ['b', 'c']);
    });
  });

  group('HiveUiController search, sort, export, and closed-box handling', () {
    test('searches across keys, fields, and values, sorts, and exports JSON',
        () async {
      final controller = HiveUiController(
        boxes: [
          HiveBoxAdapter(
            box: usersBox,
            fromJson: _UserModel.fromJson,
          ),
        ],
        liveWatch: false,
        initialDensity: HiveUiDensity.comfortable,
      );

      // Search by nested value
      controller.setEntrySearchQuery('flutter');
      expect(controller.filteredEntries.length, 1);
      expect(controller.filteredEntries.first.key, 'u_1');

      // Clear and sort descending by score
      controller.clearSearch();
      controller.sortBy('score', ascending: false);
      expect(
        controller.filteredEntries.map((e) => e.key).toList(),
        ['u_1', 'u_3', 'u_2'],
      );

      // Export selected JSON
      final exported = controller.exportActiveBoxJson(onlyKeys: ['u_2']);
      expect(exported, contains('Nadia Hassan'));
      expect(exported, isNot(contains('Amr Saied')));

      // Closed box error handling
      await usersBox.close();
      controller.refresh();
      expect(controller.lastError, contains('closed'));

      controller.dispose();
    });
  });

  group('HiveBoxesView widget tests (desktop & phone, light & dark)', () {
    testWidgets(
        'desktop light & dark render cleanly with zero overflow and inspector drawer',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      String? exportedBox;
      String? exportedJson;

      await tester.pumpWidget(
        MaterialApp(
          home: HiveBoxesView(
            hiveBoxes: {
              usersBox: _UserModel.fromJson,
              primitivesBox: (json) => json,
              emptyBox: (json) => json,
            },
            onError: (_) {},
            onExportJson: (name, json) {
              exportedBox = name;
              exportedJson = json;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Sidebar shows boxes and data table renders records
      expect(find.text('users'), findsWidgets);
      expect(find.text('Amr Saied'), findsOneWidget);
      expect(find.text('Nadia Hassan'), findsOneWidget);

      // Click a row to open side inspector drawer
      await tester.tap(find.text('Amr Saied'));
      await tester.pumpAndSettle();
      expect(find.text('Fields Tree'), findsOneWidget);
      expect(find.text('Raw JSON'), findsOneWidget);

      // Switch to Raw JSON tab
      await tester.tap(find.text('Raw JSON'));
      await tester.pumpAndSettle();
      expect(find.textContaining('"role": "admin"'), findsOneWidget);

      // Export JSON triggers callback
      await tester.tap(find.text('Export JSON'));
      await tester.pumpAndSettle();
      expect(exportedBox, 'users');
      expect(exportedJson, contains('Amr Saied'));

      // Toggle dark theme in-viewer
      await tester.tap(find.byTooltip('Switch to dark theme'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Switch to light theme'), findsOneWidget);

      // Switch to empty box and confirm graceful empty state (not error!)
      await tester.tap(find.text('empty_box'));
      await tester.pumpAndSettle();
      expect(find.text('"empty_box" is empty'), findsOneWidget);
      expect(find.text('Add First Record'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'phone viewport renders cards with zero overflow and bottom sheet inspector',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: HiveBoxesView(
            hiveBoxes: {
              usersBox: _UserModel.fromJson,
              primitivesBox: (json) => json,
            },
            onError: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Amr Saied'), findsOneWidget);
      expect(find.text('Inspect'), findsWidgets);

      // Search filtering & empty search recovery
      await tester.enterText(find.byType(TextField).first, 'nonexistent_xyz');
      await tester.pumpAndSettle();
      expect(find.text('No matching records'), findsOneWidget);
      await tester.tap(find.text('Clear Search'));
      await tester.pumpAndSettle();
      expect(find.text('Amr Saied'), findsOneWidget);

      // Tap card to open mobile inspector bottom sheet
      await tester.tap(find.text('Amr Saied'));
      await tester.pumpAndSettle();
      expect(find.text('Fields Tree'), findsOneWidget);
      await tester.tap(find.byTooltip('Close inspector'));
      await tester.pumpAndSettle();

      // Switch to primitives box chip
      await tester.tap(find.text('settings'));
      await tester.pumpAndSettle();
      expect(find.text('dark'), findsOneWidget);
      expect(find.text('retries'), findsOneWidget);
      expect(find.text('3'), findsWidgets);

      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'legacy import path and v1.x constructor signature remain 100% compatible',
        (tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: legacy.HiveBoxesView(
            appBarColor: Colors.indigo,
            columnTitleTextStyle: const TextStyle(fontWeight: FontWeight.w700),
            rowTitleTextStyle: const TextStyle(fontSize: 13),
            dateFormat: 'yyyy-MM-dd',
            hiveBoxes: {usersBox: _UserModel.fromJson},
            onError: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Amr Saied'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('add and delete record work end-to-end in UI with hive_ce box',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final ceBox = _FakeHiveCeBox('ce_config');
      addTearDown(ceBox.dispose);
      await ceBox.put('env', 'staging');

      await tester.pumpWidget(
        MaterialApp(
          home: HiveBoxesView(
            hiveBoxes: {ceBox: (json) => json},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open Add Record dialog
      await tester.tap(find.text('Add Record'));
      await tester.pumpAndSettle();

      // Fill custom key & value
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'release_channel');
      await tester.enterText(fields.at(1), 'stable');
      await tester.tap(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.widgetWithText(FilledButton, 'Add Record'),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 250));

      expect(ceBox.get('release_channel'), 'stable');
      expect(find.text('stable'), findsWidgets);

      // Delete the newly added record via row action & confirmation dialog
      await tester.tap(find.byTooltip('Delete record').last);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(FilledButton, 'Delete'),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 250));

      expect(ceBox.get('release_channel'), isNull);
      expect(tester.takeException(), isNull);
    });
  });
}
