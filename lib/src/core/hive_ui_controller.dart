import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'hive_entry.dart';
import 'hive_ui_box.dart';
import 'hive_ui_theme.dart';

/// Internal state controller managing boxes, entries, filtering, sorting,
/// pagination, multi-selection, live stream subscriptions, and CRUD mutations.
class HiveUiController extends ChangeNotifier {
  /// Creates a controller for the provided [boxes].
  HiveUiController({
    required List<HiveUiBox> boxes,
    required bool liveWatch,
    required HiveUiDensity initialDensity,
    this.onError,
    this.dateFormat,
  })  : _boxes = List<HiveUiBox>.unmodifiable(boxes),
        _liveWatch = liveWatch,
        _density = initialDensity {
    if (_boxes.isNotEmpty) {
      _selectedBoxName = _boxes.first.name;
    }
    _reloadActiveBox();
    _syncWatchSubscriptions();
  }

  /// Callback invoked on non-fatal errors.
  final ErrorCallback? onError;

  /// Optional date format pattern used in previews and exports.
  final String? dateFormat;

  List<HiveUiBox> _boxes;
  String? _selectedBoxName;
  String _boxSearchQuery = '';
  String _entrySearchQuery = '';
  String? _searchColumn;
  String? _sortColumn;
  bool _sortAscending = true;
  bool _liveWatch;
  HiveUiDensity _density;
  int _pageIndex = 0;
  int _pageSize = 25;

  List<HiveEntry> _allEntries = const <HiveEntry>[];
  List<String> _allColumns = const <String>[];
  Set<String> _visibleColumns = <String>{};
  final Set<dynamic> _selectedKeys = <dynamic>{};
  dynamic _inspectedKey;
  String? _lastError;
  DateTime? _lastRefreshedAt;
  final List<StreamSubscription<HiveUiBoxEvent>> _subscriptions =
      <StreamSubscription<HiveUiBoxEvent>>[];
  Timer? _watchDebounce;

  /// All registered boxes.
  List<HiveUiBox> get boxes => _boxes;

  /// Boxes filtered by the sidebar box search query.
  List<HiveUiBox> get filteredBoxes {
    final q = _boxSearchQuery.trim().toLowerCase();
    if (q.isEmpty) return _boxes;
    return _boxes
        .where((box) => box.name.toLowerCase().contains(q))
        .toList(growable: false);
  }

  /// Total entries across all open registered boxes.
  int get totalEntriesAcrossBoxes =>
      _boxes.fold<int>(0, (sum, box) => sum + (box.isOpen ? box.length : 0));

  /// The currently selected box, if any.
  HiveUiBox? get activeBox {
    if (_boxes.isEmpty) return null;
    if (_selectedBoxName == null) return _boxes.first;
    for (final box in _boxes) {
      if (box.name == _selectedBoxName) return box;
    }
    return _boxes.first;
  }

  /// Current sidebar search query.
  String get boxSearchQuery => _boxSearchQuery;

  /// Current entry search query.
  String get entrySearchQuery => _entrySearchQuery;

  /// Optional column filter for search (`null` searches keys + all fields).
  String? get searchColumn => _searchColumn;

  /// Active sort column (`null` = natural box order, `'__key__'` = key).
  String? get sortColumn => _sortColumn;

  /// Whether sort order is ascending.
  bool get sortAscending => _sortAscending;

  /// Whether live watch stream auto-refresh is enabled.
  bool get liveWatch => _liveWatch;

  /// Current visual row density.
  HiveUiDensity get density => _density;

  /// Current zero-based page index.
  int get pageIndex => _pageIndex;

  /// Number of entries shown per page.
  int get pageSize => _pageSize;

  /// All entries loaded from the active box before search/sort.
  List<HiveEntry> get allEntries => _allEntries;

  /// All discovered columns across entries in the active box.
  List<String> get allColumns => _allColumns;

  /// Ordered list of currently visible columns.
  List<String> get visibleColumns =>
      _allColumns.where(_visibleColumns.contains).toList(growable: false);

  /// Keys currently checked for bulk operations.
  Set<dynamic> get selectedKeys => Set<dynamic>.unmodifiable(_selectedKeys);

  /// Entry currently open in the inspector drawer, if still present.
  HiveEntry? get inspectedEntry {
    if (_inspectedKey == null) return null;
    for (final entry in _allEntries) {
      if (entry.key == _inspectedKey) return entry;
    }
    return null;
  }

  /// Last error encountered while reading the active box, if any.
  String? get lastError => _lastError;

  /// Timestamp of the last box refresh.
  DateTime? get lastRefreshedAt => _lastRefreshedAt;

  /// Entries after applying search filter and sort order.
  List<HiveEntry> get filteredEntries {
    final query = _entrySearchQuery.trim().toLowerCase();
    Iterable<HiveEntry> result = _allEntries;

    if (query.isNotEmpty) {
      result = result.where((entry) {
        if (_searchColumn == '__key__') {
          return entry.keyLabel.toLowerCase().contains(query);
        }
        if (_searchColumn != null && _searchColumn!.isNotEmpty) {
          final val = entry.fields[_searchColumn];
          return _stringifyForSearch(val).contains(query);
        }
        if (entry.keyLabel.toLowerCase().contains(query)) return true;
        for (final pair in entry.fields.entries) {
          if (pair.key.toLowerCase().contains(query)) return true;
          if (_stringifyForSearch(pair.value).contains(query)) return true;
        }
        return false;
      });
    }

    final list = result.toList();
    if (_sortColumn != null) {
      list.sort((a, b) {
        final dynamic va =
            _sortColumn == '__key__' ? a.key : a.fields[_sortColumn];
        final dynamic vb =
            _sortColumn == '__key__' ? b.key : b.fields[_sortColumn];
        final cmp = _compareDynamic(va, vb);
        return _sortAscending ? cmp : -cmp;
      });
    }
    return list;
  }

  /// Total number of pages for [filteredEntries].
  int get totalPages {
    final count = filteredEntries.length;
    if (count == 0) return 1;
    return (count / _pageSize).ceil();
  }

  /// Entries visible on the current page.
  List<HiveEntry> get pagedEntries {
    final items = filteredEntries;
    if (items.isEmpty) return const <HiveEntry>[];
    final safePage = _pageIndex.clamp(0, totalPages - 1);
    final start = safePage * _pageSize;
    final end = (start + _pageSize).clamp(0, items.length);
    return items.sublist(start, end);
  }

  /// Updates the box list when `HiveBoxesView` receives new widget props.
  void updateBoxes(List<HiveUiBox> boxes) {
    _boxes = List<HiveUiBox>.unmodifiable(boxes);
    if (_boxes.isEmpty) {
      _selectedBoxName = null;
    } else if (_selectedBoxName == null ||
        !_boxes.any((b) => b.name == _selectedBoxName)) {
      _selectedBoxName = _boxes.first.name;
    }
    _reloadActiveBox();
    _syncWatchSubscriptions();
    notifyListeners();
  }

  /// Selects a box by [boxName] and resets box-specific filters/selection.
  void selectBox(String boxName) {
    if (_selectedBoxName == boxName) return;
    _selectedBoxName = boxName;
    _entrySearchQuery = '';
    _searchColumn = null;
    _sortColumn = null;
    _sortAscending = true;
    _pageIndex = 0;
    _selectedKeys.clear();
    _inspectedKey = null;
    _reloadActiveBox();
    notifyListeners();
  }

  /// Updates the sidebar box filter query.
  void setBoxSearchQuery(String query) {
    if (_boxSearchQuery == query) return;
    _boxSearchQuery = query;
    notifyListeners();
  }

  /// Updates the active box entry search query.
  void setEntrySearchQuery(String query) {
    if (_entrySearchQuery == query) return;
    _entrySearchQuery = query;
    _pageIndex = 0;
    notifyListeners();
  }

  /// Restricts entry search to [column], or `null` to search all columns.
  void setSearchColumn(String? column) {
    if (_searchColumn == column) return;
    _searchColumn = column;
    _pageIndex = 0;
    notifyListeners();
  }

  /// Clears search query and column filter.
  void clearSearch() {
    _entrySearchQuery = '';
    _searchColumn = null;
    _pageIndex = 0;
    notifyListeners();
  }

  /// Sorts by [column], toggling asc/desc when already sorting by [column].
  void sortBy(String? column, {bool? ascending}) {
    if (column == null) {
      _sortColumn = null;
      _sortAscending = true;
    } else if (_sortColumn == column && ascending == null) {
      _sortAscending = !_sortAscending;
    } else {
      _sortColumn = column;
      _sortAscending = ascending ?? true;
    }
    _pageIndex = 0;
    notifyListeners();
  }

  /// Sets visible table columns.
  void setVisibleColumns(Iterable<String> columns) {
    final next = columns.toSet();
    if (next.isEmpty && _allColumns.isNotEmpty) {
      next.add(_allColumns.first);
    }
    _visibleColumns = next;
    notifyListeners();
  }

  /// Changes the current page index.
  void setPageIndex(int index) {
    final clamped = index.clamp(0, totalPages - 1);
    if (_pageIndex == clamped) return;
    _pageIndex = clamped;
    notifyListeners();
  }

  /// Changes the number of entries displayed per page.
  void setPageSize(int size) {
    if (_pageSize == size || size <= 0) return;
    _pageSize = size;
    _pageIndex = 0;
    notifyListeners();
  }

  /// Toggles compact vs comfortable density.
  void toggleDensity() {
    _density = _density == HiveUiDensity.compact
        ? HiveUiDensity.comfortable
        : HiveUiDensity.compact;
    notifyListeners();
  }

  /// Enables or disables live stream auto-refresh.
  void setLiveWatch(bool enabled) {
    if (_liveWatch == enabled) return;
    _liveWatch = enabled;
    _syncWatchSubscriptions();
    notifyListeners();
  }

  /// Toggles multi-selection state for [key].
  void toggleSelectKey(dynamic key) {
    if (_selectedKeys.contains(key)) {
      _selectedKeys.remove(key);
    } else {
      _selectedKeys.add(key);
    }
    notifyListeners();
  }

  /// Selects or deselects all rows on the current page.
  void toggleSelectPage(bool selectAll) {
    final pageKeys = pagedEntries.map((e) => e.key);
    if (selectAll) {
      _selectedKeys.addAll(pageKeys);
    } else {
      _selectedKeys.removeAll(pageKeys);
    }
    notifyListeners();
  }

  /// Clears all selected row keys.
  void clearSelection() {
    if (_selectedKeys.isEmpty) return;
    _selectedKeys.clear();
    notifyListeners();
  }

  /// Opens or closes the desktop inspector panel for [key].
  void inspectKey(dynamic key) {
    _inspectedKey = key;
    notifyListeners();
  }

  /// Reloads entries from the active box immediately.
  void refresh() {
    _reloadActiveBox();
    notifyListeners();
  }

  /// Inserts or updates a record in the active box.
  ///
  /// When [key] is `null`, the record is appended with `box.add(...)`.
  Future<bool> saveEntry({
    required dynamic value,
    dynamic key,
  }) async {
    final box = activeBox;
    if (box == null) {
      _reportError('No box selected.');
      return false;
    }
    if (!box.isOpen) {
      _reportError('Box "${box.name}" is closed and cannot be modified.');
      return false;
    }
    try {
      dynamic toStore = value;
      if (box.fromJson != null && value is Map<String, dynamic>) {
        toStore = box.fromJson!(value);
      }
      if (key == null) {
        final newKey = await box.add(toStore);
        _inspectedKey = newKey;
      } else {
        await box.put(key, toStore);
        _inspectedKey = key;
      }
      _reloadActiveBox();
      notifyListeners();
      return true;
    } catch (e) {
      _reportError('Failed to save entry in "${box.name}": $e');
      return false;
    }
  }

  /// Deletes entries matching [keys] from the active box.
  ///
  /// Deletes by actual Hive key (not positional index) so multi-row deletion
  /// is always exact and never shifts indices.
  Future<int> deleteKeys(Iterable<dynamic> keys) async {
    final box = activeBox;
    if (box == null || !box.isOpen) {
      _reportError('Active box is unavailable.');
      return 0;
    }
    final keyList = keys.toList(growable: false);
    if (keyList.isEmpty) return 0;

    var deleted = 0;
    try {
      for (final key in keyList) {
        await box.delete(key);
        _selectedKeys.remove(key);
        if (_inspectedKey == key) {
          _inspectedKey = null;
        }
        deleted++;
      }
      _reloadActiveBox();
      notifyListeners();
      return deleted;
    } catch (e) {
      _reportError('Failed to delete entries from "${box.name}": $e');
      _reloadActiveBox();
      notifyListeners();
      return deleted;
    }
  }

  /// Clears every entry in the active box.
  Future<bool> clearActiveBox() async {
    final box = activeBox;
    if (box == null || !box.isOpen) {
      _reportError('Active box is unavailable.');
      return false;
    }
    try {
      await box.clear();
      _selectedKeys.clear();
      _inspectedKey = null;
      _pageIndex = 0;
      _reloadActiveBox();
      notifyListeners();
      return true;
    } catch (e) {
      _reportError('Failed to clear "${box.name}": $e');
      return false;
    }
  }

  /// Builds a pretty-printed JSON export of the active box (or only
  /// [onlyKeys] when provided).
  String exportActiveBoxJson({Iterable<dynamic>? onlyKeys}) {
    final keyFilter = onlyKeys?.toSet();
    final entriesToExport = keyFilter == null
        ? _allEntries
        : _allEntries.where((e) => keyFilter.contains(e.key));

    final payload = <String, dynamic>{
      for (final entry in entriesToExport)
        entry.keyLabel: HiveEntrySerializer.toJsonEncodable(
          entry.normalizedValue,
          dateFormat: dateFormat,
        ),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Helper to convert `Map<dynamic, FromJsonConverter>` (standard `hive` or
  /// `hive_ce` boxes) and `List<HiveUiBox>` inputs into one unified box list.
  static List<HiveUiBox> combineBoxes({
    required Map<dynamic, FromJsonConverter> hiveBoxes,
    required List<HiveUiBox> customBoxes,
  }) {
    final combined = <HiveUiBox>[
      for (final entry in hiveBoxes.entries)
        HiveUiBox.fromBox(entry.key, fromJson: entry.value),
      ...customBoxes,
    ];
    return combined;
  }

  void _reloadActiveBox() {
    final box = activeBox;
    if (box == null) {
      _allEntries = const <HiveEntry>[];
      _allColumns = const <String>[];
      _visibleColumns = <String>{};
      _lastError = null;
      _lastRefreshedAt = DateTime.now();
      return;
    }

    if (!box.isOpen) {
      _allEntries = const <HiveEntry>[];
      _allColumns = const <String>[];
      _visibleColumns = <String>{};
      _lastError = 'Box "${box.name}" is currently closed.';
      _lastRefreshedAt = DateTime.now();
      return;
    }

    try {
      final loaded = <HiveEntry>[];
      final discoveredColumns = <String>{};

      for (final key in box.keys) {
        final raw = box.get(key);
        final entry = HiveEntrySerializer.fromRaw(
          key: key,
          rawValue: raw,
          toJson: box.toJson,
        );
        loaded.add(entry);
        discoveredColumns.addAll(entry.fields.keys);
      }

      _allEntries = loaded;
      final newColumns = discoveredColumns.toList(growable: false);
      final previousSet = _allColumns.toSet();
      _allColumns = newColumns;

      if (_visibleColumns.isEmpty || previousSet.isEmpty) {
        _visibleColumns = newColumns.toSet();
      } else {
        // Keep existing choices while automatically showing newly appeared columns.
        final added = newColumns.where((c) => !previousSet.contains(c));
        _visibleColumns = _visibleColumns
            .where((c) => newColumns.contains(c))
            .toSet()
          ..addAll(added);
        if (_visibleColumns.isEmpty && newColumns.isNotEmpty) {
          _visibleColumns = newColumns.toSet();
        }
      }

      // Drop stale selected keys.
      final validKeys = loaded.map((e) => e.key).toSet();
      _selectedKeys.removeWhere((k) => !validKeys.contains(k));
      if (_inspectedKey != null && !validKeys.contains(_inspectedKey)) {
        _inspectedKey = null;
      }

      if (_pageIndex >= totalPages) {
        _pageIndex = (totalPages - 1).clamp(0, totalPages);
      }
      _lastError = null;
      _lastRefreshedAt = DateTime.now();
    } catch (e) {
      _allEntries = const <HiveEntry>[];
      _lastError = 'Could not read box "${box.name}": $e';
      _reportError(_lastError!);
    }
  }

  void _syncWatchSubscriptions() {
    for (final sub in _subscriptions) {
      sub.cancel();
    }
    _subscriptions.clear();

    if (!_liveWatch) return;

    for (final box in _boxes) {
      if (!box.isOpen) continue;
      try {
        final sub = box.watch().listen(
          (_) {
            _watchDebounce?.cancel();
            _watchDebounce = Timer(const Duration(milliseconds: 120), () {
              _reloadActiveBox();
              notifyListeners();
            });
          },
          onError: (_) {},
        );
        _subscriptions.add(sub);
      } catch (_) {
        // Ignore boxes without a live watch stream.
      }
    }
  }

  void _reportError(String message) {
    onError?.call(message);
  }

  static String _stringifyForSearch(dynamic value) {
    if (value == null) return 'null';
    if (value is Map || value is List) {
      try {
        return jsonEncode(HiveEntrySerializer.toJsonEncodable(value))
            .toLowerCase();
      } catch (_) {
        return value.toString().toLowerCase();
      }
    }
    return value.toString().toLowerCase();
  }

  static int _compareDynamic(dynamic a, dynamic b) {
    if (a == null && b == null) return 0;
    if (a == null) return -1;
    if (b == null) return 1;
    if (a is num && b is num) return a.compareTo(b);
    if (a is DateTime && b is DateTime) return a.compareTo(b);
    if (a is bool && b is bool) {
      return (a ? 1 : 0).compareTo(b ? 1 : 0);
    }
    return a.toString().toLowerCase().compareTo(b.toString().toLowerCase());
  }

  @override
  void dispose() {
    _watchDebounce?.cancel();
    for (final sub in _subscriptions) {
      sub.cancel();
    }
    _subscriptions.clear();
    super.dispose();
  }
}
