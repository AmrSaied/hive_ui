import 'dart:async';

/// Signature for notifying host apps about non-fatal inspector errors.
typedef ErrorCallback = void Function(String errorMessage);

/// Signature for converting a JSON map or dynamic value back into a stored
/// model instance when adding or editing records.
typedef FromJsonConverter = dynamic Function(dynamic json);

/// Signature for serializing a stored model value into a JSON-compatible
/// representation (`Map`, `List`, primitive, or `null`).
typedef ToJsonConverter = dynamic Function(dynamic value);

/// Signature for handling exported box JSON content (for example saving to a
/// file or sharing).
typedef ExportJsonCallback = void Function(String boxName, String jsonContent);

/// Legacy callback signature preserved for backwards compatibility with v1.x.
typedef FieldPressedCallback = void Function(
  String boxName,
  String fieldName,
  Map<String, dynamic> objectAsJson, {
  int? objectIndex,
});

/// Represents a change event emitted by a watched [HiveUiBox].
class HiveUiBoxEvent {
  /// Creates a box change event.
  const HiveUiBoxEvent({
    required this.key,
    this.value,
    this.deleted = false,
  });

  /// The key of the entry that changed.
  final dynamic key;

  /// The updated value, or `null` when [deleted] is `true`.
  final dynamic value;

  /// Whether the entry was deleted.
  final bool deleted;
}

/// Storage-agnostic adapter representing a single box displayed by
/// `HiveBoxesView`.
///
/// Works seamlessly with `package:hive`, `package:hive_flutter`,
/// `package:hive_ce`, `package:hive_ce_flutter`, or any custom key-value store
/// without introducing transitive `dart:html` or Hive version conflicts (full
/// WebAssembly / WASM support across all 6 Flutter platforms).
abstract class HiveUiBox {
  /// Base constructor for [HiveUiBox] implementations.
  const HiveUiBox();

  /// Wraps any Hive-compatible box instance — including `package:hive` and
  /// `package:hive_ce` `Box` objects — using structural duck typing.
  ///
  /// The [box] object must expose standard Hive `Box` members:
  /// `name`, `isOpen`, `length`, `keys`, `get(key)`, `put(key, value)`,
  /// `add(value)`, `delete(key)`, `clear()`, and optionally `watch()`.
  ///
  /// Provide [fromJson] to enable adding and editing typed model objects, and
  /// optionally [toJson] if the stored model does not expose a `toJson()`
  /// method.
  factory HiveUiBox.fromBox(
    dynamic box, {
    FromJsonConverter? fromJson,
    ToJsonConverter? toJson,
    String? displayName,
  }) {
    if (box is HiveUiBox) {
      return box;
    }
    return HiveBoxAdapter(
      box: box,
      fromJson: fromJson,
      toJson: toJson,
      displayName: displayName,
    );
  }

  /// Creates a strongly-typed [CustomHiveUiBox] from explicit callbacks.
  ///
  /// Ideal for `hive_ce`, encrypted wrappers, or custom storage backends when
  /// you want strict compile-time typing.
  factory HiveUiBox.custom({
    required String name,
    required bool Function() isOpen,
    required Iterable<dynamic> Function() keys,
    required dynamic Function(dynamic key) get,
    required Future<void> Function(dynamic key, dynamic value) put,
    required Future<int> Function(dynamic value) add,
    required Future<void> Function(dynamic key) delete,
    required Future<int> Function() clear,
    Stream<HiveUiBoxEvent> Function()? watch,
    int Function()? length,
    FromJsonConverter? fromJson,
    ToJsonConverter? toJson,
  }) {
    return CustomHiveUiBox(
      name: name,
      isOpenCallback: isOpen,
      keysCallback: keys,
      getCallback: get,
      putCallback: put,
      addCallback: add,
      deleteCallback: delete,
      clearCallback: clear,
      watchCallback: watch,
      lengthCallback: length,
      fromJson: fromJson,
      toJson: toJson,
    );
  }

  /// Display name of the box.
  String get name;

  /// Whether the box is currently open and readable.
  bool get isOpen;

  /// Number of entries currently stored in the box.
  int get length;

  /// All keys currently present in the box.
  Iterable<dynamic> get keys;

  /// Reads the stored value for [key].
  dynamic get(dynamic key);

  /// Inserts or updates [value] at [key].
  Future<void> put(dynamic key, dynamic value);

  /// Adds [value] with an auto-incremented integer key and returns that key.
  Future<int> add(dynamic value);

  /// Deletes the entry at [key].
  Future<void> delete(dynamic key);

  /// Removes all entries from the box and returns the number removed.
  Future<int> clear();

  /// Stream of live mutation events emitted by the underlying box.
  Stream<HiveUiBoxEvent> watch();

  /// Optional converter used to reconstruct typed objects from JSON.
  FromJsonConverter? get fromJson;

  /// Optional converter used to serialize stored values to JSON.
  ToJsonConverter? get toJson;
}

/// Built-in [HiveUiBox] adapter compatible with both `package:hive` and
/// `package:hive_ce` `Box` instances.
class HiveBoxAdapter extends HiveUiBox {
  /// Creates an adapter for any Hive or Hive CE [box].
  const HiveBoxAdapter({
    required this.box,
    this.fromJson,
    this.toJson,
    String? displayName,
  }) : _displayName = displayName;

  /// The underlying Hive or Hive CE `Box` instance.
  final dynamic box;

  final String? _displayName;

  @override
  final FromJsonConverter? fromJson;

  @override
  final ToJsonConverter? toJson;

  @override
  String get name => _displayName ?? (box.name as String);

  @override
  bool get isOpen => box.isOpen as bool;

  @override
  int get length => isOpen ? (box.length as int) : 0;

  @override
  Iterable<dynamic> get keys =>
      isOpen ? (box.keys as Iterable<dynamic>) : const <dynamic>[];

  @override
  dynamic get(dynamic key) => box.get(key);

  @override
  Future<void> put(dynamic key, dynamic value) async {
    await box.put(key, value);
  }

  @override
  Future<int> add(dynamic value) async {
    final result = await box.add(value);
    return result is int ? result : 0;
  }

  @override
  Future<void> delete(dynamic key) async {
    await box.delete(key);
  }

  @override
  Future<int> clear() async {
    final result = await box.clear();
    return result is int ? result : 0;
  }

  @override
  Stream<HiveUiBoxEvent> watch() {
    if (!isOpen) {
      return const Stream<HiveUiBoxEvent>.empty();
    }
    try {
      final dynamic stream = box.watch();
      if (stream is Stream<dynamic>) {
        return stream.map(
          (dynamic event) => HiveUiBoxEvent(
            key: event.key,
            value: event.value,
            deleted: event.deleted == true,
          ),
        );
      }
    } catch (_) {
      // Box does not expose a compatible watch() stream.
    }
    return const Stream<HiveUiBoxEvent>.empty();
  }
}

/// Explicitly typed [HiveUiBox] implementation backed by caller-provided
/// callbacks.
///
/// Works seamlessly with `hive_ce`, `hive_ce_flutter`, or any other local
/// key-value database.
class CustomHiveUiBox extends HiveUiBox {
  /// Creates a custom box adapter with explicit storage callbacks.
  const CustomHiveUiBox({
    required this.name,
    required this.isOpenCallback,
    required this.keysCallback,
    required this.getCallback,
    required this.putCallback,
    required this.addCallback,
    required this.deleteCallback,
    required this.clearCallback,
    this.watchCallback,
    this.lengthCallback,
    this.fromJson,
    this.toJson,
  });

  @override
  final String name;

  /// Returns whether the underlying box is open.
  final bool Function() isOpenCallback;

  /// Returns all keys currently stored in the box.
  final Iterable<dynamic> Function() keysCallback;

  /// Reads the value associated with a key.
  final dynamic Function(dynamic key) getCallback;

  /// Stores a value at a key.
  final Future<void> Function(dynamic key, dynamic value) putCallback;

  /// Appends a value with an auto-increment key.
  final Future<int> Function(dynamic value) addCallback;

  /// Deletes a single key.
  final Future<void> Function(dynamic key) deleteCallback;

  /// Clears all entries and returns the count removed.
  final Future<int> Function() clearCallback;

  /// Optional callback returning a live watch stream.
  final Stream<HiveUiBoxEvent> Function()? watchCallback;

  /// Optional callback returning the entry count.
  final int Function()? lengthCallback;

  @override
  final FromJsonConverter? fromJson;

  @override
  final ToJsonConverter? toJson;

  @override
  bool get isOpen => isOpenCallback();

  @override
  int get length {
    if (!isOpen) return 0;
    return lengthCallback?.call() ?? keysCallback().length;
  }

  @override
  Iterable<dynamic> get keys => isOpen ? keysCallback() : const <dynamic>[];

  @override
  dynamic get(dynamic key) => getCallback(key);

  @override
  Future<void> put(dynamic key, dynamic value) => putCallback(key, value);

  @override
  Future<int> add(dynamic value) => addCallback(value);

  @override
  Future<void> delete(dynamic key) => deleteCallback(key);

  @override
  Future<int> clear() => clearCallback();

  @override
  Stream<HiveUiBoxEvent> watch() {
    if (!isOpen || watchCallback == null) {
      return const Stream<HiveUiBoxEvent>.empty();
    }
    return watchCallback!();
  }
}
