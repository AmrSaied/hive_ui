import 'dart:convert';
import 'dart:math' as math;

import 'hive_ui_box.dart';

/// Semantic classification of a stored Hive value or field.
enum HiveValueType {
  /// Plain string or text.
  string,

  /// Integer or floating-point number.
  number,

  /// Boolean flag (`true` or `false`).
  boolean,

  /// Date and time value.
  dateTime,

  /// Key-value map or serialized object.
  object,

  /// Ordered list of items.
  list,

  /// Null value.
  nullValue,
}

/// Normalized representation of a single key-value entry inside a [HiveUiBox].
class HiveEntry {
  /// Creates a normalized entry snapshot.
  const HiveEntry({
    required this.key,
    required this.rawValue,
    required this.normalizedValue,
    required this.fields,
    required this.valueType,
    required this.isStructuredObject,
    required this.isFallbackString,
  });

  /// The exact key stored in the Hive box (`String`, `int`, etc.).
  final dynamic key;

  /// Original value returned by `box.get(key)`.
  final dynamic rawValue;

  /// JSON-safe normalized representation of [rawValue].
  final dynamic normalizedValue;

  /// Flattened top-level fields map for tabular display and editing.
  ///
  /// For structured objects/maps this contains the object's keys; for
  /// primitives or lists this contains `{'value': normalizedValue}`.
  final Map<String, dynamic> fields;

  /// Semantic type of the entry's root value.
  final HiveValueType valueType;

  /// Whether [rawValue] normalized to a `Map<String, dynamic>`.
  final bool isStructuredObject;

  /// Whether [rawValue] was an unrecognized custom object that fell back to
  /// `toString()`.
  final bool isFallbackString;

  /// String representation of [key] used for badges, search, and sorting.
  String get keyLabel => key.toString();

  /// Encodes this entry as indented JSON for clipboard copy and inspection.
  String toPrettyJson({String? dateFormat}) {
    final safe = HiveEntrySerializer.toJsonEncodable(
      normalizedValue,
      dateFormat: dateFormat,
    );
    return const JsonEncoder.withIndent('  ').convert(safe);
  }
}

/// Safely normalizes arbitrary Hive values (custom models with `toJson`,
/// nested `Map`s, `List`s, primitives, `DateTime`, `Enum`, and `null`) into
/// inspectable and editable representations without throwing runtime crashes.
class HiveEntrySerializer {
  HiveEntrySerializer._();

  static final math.Random _random = math.Random();

  /// Classifies any dynamic [value] into a [HiveValueType].
  static HiveValueType detectType(dynamic value) {
    if (value == null) return HiveValueType.nullValue;
    if (value is bool) return HiveValueType.boolean;
    if (value is num) return HiveValueType.number;
    if (value is DateTime) return HiveValueType.dateTime;
    if (value is Map) return HiveValueType.object;
    if (value is List) return HiveValueType.list;
    if (value is String && _looksLikeIsoDate(value)) {
      return HiveValueType.dateTime;
    }
    return HiveValueType.string;
  }

  /// Normalizes a single box entry into a [HiveEntry].
  static HiveEntry fromRaw({
    required dynamic key,
    required dynamic rawValue,
    ToJsonConverter? toJson,
  }) {
    var fallback = false;
    dynamic normalized;

    if (toJson != null && rawValue != null) {
      try {
        normalized = _deepNormalize(toJson(rawValue));
      } catch (_) {
        normalized = _normalizeUnknown(rawValue, onFallback: () {
          fallback = true;
        });
      }
    } else {
      normalized = _normalizeUnknown(rawValue, onFallback: () {
        fallback = true;
      });
    }

    if (normalized is Map<String, dynamic>) {
      return HiveEntry(
        key: key,
        rawValue: rawValue,
        normalizedValue: normalized,
        fields: Map<String, dynamic>.from(normalized),
        valueType: HiveValueType.object,
        isStructuredObject: true,
        isFallbackString: fallback,
      );
    }

    return HiveEntry(
      key: key,
      rawValue: rawValue,
      normalizedValue: normalized,
      fields: <String, dynamic>{'value': normalized},
      valueType: detectType(normalized),
      isStructuredObject: false,
      isFallbackString: fallback,
    );
  }

  /// Converts a normalized value into a JSON-encodable tree suitable for
  /// `jsonEncode`.
  static dynamic toJsonEncodable(dynamic value, {String? dateFormat}) {
    if (value == null || value is bool || value is num || value is String) {
      return value;
    }
    if (value is DateTime) {
      return formatDateTime(value, pattern: dateFormat);
    }
    if (value is Enum) {
      return value.name;
    }
    if (value is Map) {
      return value.map<String, dynamic>(
        (dynamic k, dynamic v) => MapEntry<String, dynamic>(
          k.toString(),
          toJsonEncodable(v, dateFormat: dateFormat),
        ),
      );
    }
    if (value is Iterable) {
      return value
          .map<dynamic>(
            (dynamic item) => toJsonEncodable(item, dateFormat: dateFormat),
          )
          .toList();
    }
    return value.toString();
  }

  /// Deep-copies a JSON-compatible structure so dialog edits never mutate live
  /// UI state prematurely.
  static dynamic deepClone(dynamic value) {
    if (value is Map) {
      return value.map<String, dynamic>(
        (dynamic k, dynamic v) =>
            MapEntry<String, dynamic>(k.toString(), deepClone(v)),
      );
    }
    if (value is List) {
      return value.map<dynamic>(deepClone).toList();
    }
    return value;
  }

  /// Formats a [DateTime] using a lightweight pure-Dart pattern formatter
  /// supporting `yyyy`, `MM`, `dd`, `HH`, `mm`, and `ss`.
  static String formatDateTime(DateTime dt, {String? pattern}) {
    if (pattern == null || pattern.trim().isEmpty) {
      return dt.toIso8601String();
    }
    String two(int n) => n.toString().padLeft(2, '0');
    String four(int n) => n.toString().padLeft(4, '0');
    return pattern
        .replaceAll('yyyy', four(dt.year))
        .replaceAll('MM', two(dt.month))
        .replaceAll('dd', two(dt.day))
        .replaceAll('HH', two(dt.hour))
        .replaceAll('mm', two(dt.minute))
        .replaceAll('ss', two(dt.second));
  }

  /// Generates a RFC-4122-like random v4 UUID string without external packages.
  static String generateId() {
    const hex = '0123456789abcdef';
    final chars = List<String>.generate(36, (_) => hex[_random.nextInt(16)]);
    chars[8] = '-';
    chars[13] = '-';
    chars[14] = '4';
    chars[18] = '-';
    final variant = (int.parse(chars[19], radix: 16) & 0x3) | 0x8;
    chars[19] = hex[variant];
    chars[23] = '-';
    return chars.join();
  }

  /// Formats a single value as concise display text for table cells and cards.
  static String formatPreview(dynamic value, {String? dateFormat}) {
    if (value == null) return 'null';
    if (value is bool) return value ? 'true' : 'false';
    if (value is DateTime) {
      return formatDateTime(value, pattern: dateFormat ?? 'yyyy-MM-dd HH:mm');
    }
    if (value is Map) {
      return '{${value.length} ${value.length == 1 ? 'field' : 'fields'}}';
    }
    if (value is List) {
      return '[${value.length} ${value.length == 1 ? 'item' : 'items'}]';
    }
    return value.toString();
  }

  static dynamic _normalizeUnknown(
    dynamic value, {
    required void Function() onFallback,
  }) {
    if (value == null ||
        value is bool ||
        value is num ||
        value is String ||
        value is DateTime) {
      return value;
    }
    if (value is Enum) {
      return value.name;
    }
    if (value is Map) {
      return _deepNormalize(value);
    }
    if (value is Iterable) {
      return value
          .map<dynamic>(
            (dynamic item) => _normalizeUnknown(item, onFallback: onFallback),
          )
          .toList();
    }
    // Attempt standard toJson() method dynamically for Hive models.
    try {
      final dynamic converted = (value as dynamic).toJson();
      if (converted is Map || converted is List) {
        return _deepNormalize(converted);
      }
      if (converted != null) {
        return converted;
      }
    } catch (_) {
      // Model does not expose toJson() — fall back gracefully.
    }
    onFallback();
    return value.toString();
  }

  static dynamic _deepNormalize(dynamic value) {
    if (value == null ||
        value is bool ||
        value is num ||
        value is String ||
        value is DateTime) {
      return value;
    }
    if (value is Enum) {
      return value.name;
    }
    if (value is Map) {
      return value.map<String, dynamic>(
        (dynamic k, dynamic v) =>
            MapEntry<String, dynamic>(k.toString(), _deepNormalize(v)),
      );
    }
    if (value is Iterable) {
      return value.map<dynamic>(_deepNormalize).toList();
    }
    try {
      final dynamic converted = (value as dynamic).toJson();
      return _deepNormalize(converted);
    } catch (_) {
      return value.toString();
    }
  }

  static bool _looksLikeIsoDate(String value) {
    if (value.length < 10 || value.length > 35) return false;
    final isoPrefix = RegExp(r'^\d{4}-\d{2}-\d{2}([T ]\d{2}:\d{2})?');
    if (!isoPrefix.hasMatch(value)) return false;
    return DateTime.tryParse(value) != null;
  }
}
