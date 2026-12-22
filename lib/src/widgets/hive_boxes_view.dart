import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/hive_entry.dart';
import '../core/hive_ui_box.dart';
import '../core/hive_ui_controller.dart';
import '../core/hive_ui_theme.dart';
import 'columns_selector_dialog.dart';
import 'desktop_data_table.dart';
import 'empty_error_states.dart';
import 'filter_action_bar.dart';
import 'mobile_box_bar.dart';
import 'mobile_entry_list.dart';
import 'record_editor_dialog.dart';
import 'record_inspector.dart';
import 'sidebar_navigator.dart';
import 'toolbar_header.dart';

/// A modern, adaptive database inspector UI for Hive and Hive CE boxes.
///
/// Supports both classic `package:hive` / `package:hive_flutter` boxes via
/// [hiveBoxes] (100% backwards-compatible with v1.x) and `package:hive_ce` /
/// custom boxes via [boxes] using [HiveUiBox.fromBox] or [CustomHiveUiBox].
///
/// Automatically adapts between a desktop studio layout (`>= 840px`, with
/// sidebar navigator, sortable data table, and slide-over JSON inspector) and
/// a touch-friendly mobile card layout (`< 840px`, with box pills and modal
/// inspector sheets), in both light and dark themes.
class HiveBoxesView extends StatefulWidget {
  /// Creates a [HiveBoxesView] inspector screen.
  const HiveBoxesView({
    super.key,
    this.hiveBoxes = const <dynamic, FromJsonConverter>{},
    this.boxes = const <HiveUiBox>[],
    this.onError,
    this.appBarColor,
    this.columnTitleTextStyle,
    this.rowTitleTextStyle,
    this.dateFormat,
    this.theme,
    this.initialThemeMode,
    this.liveWatch = true,
    this.title = 'Hive Inspector',
    this.onExportJson,
    this.readOnly = false,
  });

  /// Map of Hive or Hive CE `Box` instances to their `fromJson` converters.
  ///
  /// Accepts both `package:hive` and `package:hive_ce` `Box` instances
  /// directly, preserving 100% backwards compatibility with v1.x. Can be
  /// combined with or replaced by [boxes].
  final Map<dynamic, FromJsonConverter> hiveBoxes;

  /// List of [HiveUiBox] adapters — use [HiveUiBox.fromBox] for `hive_ce`
  /// boxes or [CustomHiveUiBox] for custom key-value stores.
  final List<HiveUiBox> boxes;

  /// Optional error callback notified whenever a box read or write fails.
  final ErrorCallback? onError;

  /// Optional override for the top toolbar background color.
  final Color? appBarColor;

  /// Optional override for column header text styling.
  final TextStyle? columnTitleTextStyle;

  /// Optional override for table cell text styling.
  final TextStyle? rowTitleTextStyle;

  /// Optional date formatting pattern (for example `'yyyy-MM-dd HH:mm'`).
  final String? dateFormat;

  /// Optional theme customization for colors, density, and typography.
  final HiveUiTheme? theme;

  /// Optional initial light/dark theme override inside the inspector.
  ///
  /// When `null`, follows the ambient `Theme.of(context).brightness`.
  final ThemeMode? initialThemeMode;

  /// Whether live auto-refresh via `box.watch()` streams starts enabled.
  final bool liveWatch;

  /// Title rendered in the top toolbar.
  final String title;

  /// Optional callback invoked when the user exports a box as JSON.
  ///
  /// When omitted, the JSON payload is copied directly to the clipboard.
  final ExportJsonCallback? onExportJson;

  /// When `true`, hides all create, edit, delete, and clear controls.
  final bool readOnly;

  @override
  State<HiveBoxesView> createState() => _HiveBoxesViewState();
}

class _HiveBoxesViewState extends State<HiveBoxesView> {
  static const double _wideBreakpoint = 840.0;

  late final HiveUiController _controller;
  ThemeMode? _themeModeOverride;

  @override
  void initState() {
    super.initState();
    _themeModeOverride = widget.initialThemeMode;
    _controller = HiveUiController(
      boxes: HiveUiController.combineBoxes(
        hiveBoxes: widget.hiveBoxes,
        customBoxes: widget.boxes,
      ),
      liveWatch: widget.liveWatch,
      initialDensity: widget.theme?.initialDensity ?? HiveUiDensity.comfortable,
      onError: _handleError,
      dateFormat: widget.dateFormat,
    );
  }

  @override
  void didUpdateWidget(covariant HiveBoxesView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.hiveBoxes != widget.hiveBoxes ||
        oldWidget.boxes != widget.boxes) {
      _controller.updateBoxes(
        HiveUiController.combineBoxes(
          hiveBoxes: widget.hiveBoxes,
          customBoxes: widget.boxes,
        ),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Brightness _resolveBrightness(BuildContext context) {
    switch (_themeModeOverride) {
      case ThemeMode.dark:
        return Brightness.dark;
      case ThemeMode.light:
        return Brightness.light;
      case ThemeMode.system:
      case null:
        return Theme.of(context).brightness;
    }
  }

  void _toggleTheme(Brightness currentBrightness) {
    setState(() {
      _themeModeOverride = currentBrightness == Brightness.dark
          ? ThemeMode.light
          : ThemeMode.dark;
    });
  }

  void _handleError(String message) {
    widget.onError?.call(message);
    if (mounted) {
      _showToast(message, isError: true);
    }
  }

  void _showToast(String message, {bool isError = false}) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          backgroundColor:
              isError ? const Color(0xFFDC2626) : const Color(0xFF0F172A),
          content: Text(
            message,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
        ),
      );
  }

  Future<void> _copyText(String text, String label) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      _showToast('Copied $label to clipboard');
    }
  }

  Future<void> _exportBoxJson() async {
    final box = _controller.activeBox;
    if (box == null) return;
    final json = _controller.exportActiveBoxJson();
    if (widget.onExportJson != null) {
      widget.onExportJson!(box.name, json);
      _showToast('Exported "${box.name}" JSON');
    } else {
      await _copyText(json, '"${box.name}" JSON');
    }
  }

  Future<void> _openEditor(HiveUiPalette palette, {HiveEntry? entry}) async {
    final box = _controller.activeBox;
    if (box == null) return;
    final result = await showDialog<RecordEditorResult>(
      context: context,
      builder: (_) => RecordEditorDialog(
        boxName: box.name,
        palette: palette,
        monospaceFontFamily: widget.theme?.monospaceFontFamily ?? 'monospace',
        existingEntry: entry,
        suggestedColumns: _controller.allColumns,
        dateFormat: widget.dateFormat,
      ),
    );
    if (result == null) return;
    final saved = await _controller.saveEntry(
      key: result.key,
      value: result.value,
    );
    if (saved && mounted) {
      _showToast(entry == null ? 'Record added' : 'Record updated');
    }
  }

  Future<void> _confirmDeleteEntries(
    HiveUiPalette palette,
    Iterable<dynamic> keys,
  ) async {
    final keyList = keys.toList(growable: false);
    if (keyList.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: palette.border),
        ),
        title: Text(
          keyList.length == 1
              ? 'Delete Record?'
              : 'Delete ${keyList.length} Records?',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: palette.textPrimary,
          ),
        ),
        content: Text(
          keyList.length == 1
              ? 'Record "${keyList.first}" will be permanently removed from "${_controller.activeBox?.name}".'
              : '${keyList.length} selected records will be permanently removed from "${_controller.activeBox?.name}".',
          style: TextStyle(color: palette.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child:
                Text('Cancel', style: TextStyle(color: palette.textSecondary)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: palette.danger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final count = await _controller.deleteKeys(keyList);
      if (count > 0 && mounted) {
        _showToast(
          count == 1 ? 'Deleted 1 record' : 'Deleted $count records',
        );
      }
    }
  }

  Future<void> _confirmClearBox(HiveUiPalette palette) async {
    final box = _controller.activeBox;
    if (box == null) return;

    var doubleChecked = false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: palette.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: palette.border),
          ),
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: palette.danger),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Clear "${box.name}"?',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'This permanently deletes all ${box.length} entries inside "${box.name}".',
                style: TextStyle(color: palette.textSecondary),
              ),
              const SizedBox(height: 12),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: doubleChecked,
                activeColor: palette.danger,
                title: Text(
                  'I understand this cannot be undone',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: palette.textPrimary,
                  ),
                ),
                onChanged: (v) =>
                    setDialogState(() => doubleChecked = v == true),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(
                'Cancel',
                style: TextStyle(color: palette.textSecondary),
              ),
            ),
            FilledButton(
              onPressed: doubleChecked ? () => Navigator.pop(ctx, true) : null,
              style: FilledButton.styleFrom(
                backgroundColor: palette.danger,
                foregroundColor: Colors.white,
              ),
              child: const Text('Clear Box'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      final cleared = await _controller.clearActiveBox();
      if (cleared && mounted) {
        _showToast('Cleared "${box.name}"');
      }
    }
  }

  Future<void> _openColumnsDialog(HiveUiPalette palette) async {
    final result = await showDialog<List<String>>(
      context: context,
      builder: (_) => ColumnsSelectorDialog(
        allColumns: _controller.allColumns,
        selectedColumns: _controller.visibleColumns,
        palette: palette,
      ),
    );
    if (result != null) {
      _controller.setVisibleColumns(result);
    }
  }

  void _openMobileInspectorSheet(HiveUiPalette palette, HiveEntry entry) {
    final boxName = _controller.activeBox?.name ?? '';
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => FractionallySizedBox(
        heightFactor: 0.82,
        child: RecordInspectorPanel(
          entry: entry,
          boxName: boxName,
          readOnly: widget.readOnly,
          palette: palette,
          monospaceFontFamily: widget.theme?.monospaceFontFamily ?? 'monospace',
          dateFormat: widget.dateFormat,
          isBottomSheet: true,
          onClose: () => Navigator.pop(ctx),
          onCopyJson: () => _copyText(
            entry.toPrettyJson(dateFormat: widget.dateFormat),
            'record "${entry.keyLabel}"',
          ),
          onCopyFieldValue: (label, val) => _copyText(
            val is Map || val is List
                ? const JsonEncoder.withIndent('  ').convert(
                    HiveEntrySerializer.toJsonEncodable(
                      val,
                      dateFormat: widget.dateFormat,
                    ),
                  )
                : '$val',
            '"$label"',
          ),
          onEdit: () {
            Navigator.pop(ctx);
            _openEditor(palette, entry: entry);
          },
          onDelete: () {
            Navigator.pop(ctx);
            _confirmDeleteEntries(palette, [entry.key]);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final brightness = _resolveBrightness(context);
    final palette = HiveUiPalette.resolve(
      brightness: brightness,
      primaryOverride: widget.theme?.primaryColor,
      appBarOverride: widget.appBarColor ?? widget.theme?.appBarColor,
    );
    final mono = widget.theme?.monospaceFontFamily ?? 'monospace';
    final canPop = Navigator.canPop(context);

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final activeBox = _controller.activeBox;

        return Theme(
          data: Theme.of(context).copyWith(
            brightness: brightness,
            scaffoldBackgroundColor: palette.canvas,
            colorScheme: ColorScheme.fromSeed(
              seedColor: palette.primary,
              brightness: brightness,
            ),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= _wideBreakpoint;
              return Scaffold(
                backgroundColor: palette.canvas,
                body: Column(
                  children: [
                    ToolbarHeader(
                      title: widget.title,
                      activeBoxName: activeBox?.name,
                      isWide: isWide,
                      liveWatch: _controller.liveWatch,
                      isDark: palette.isDark,
                      density: _controller.density,
                      readOnly: widget.readOnly,
                      canPop: canPop,
                      palette: palette,
                      onToggleLiveWatch: () =>
                          _controller.setLiveWatch(!_controller.liveWatch),
                      onToggleTheme: () => _toggleTheme(brightness),
                      onToggleDensity: _controller.toggleDensity,
                      onRefresh: () {
                        _controller.refresh();
                        _showToast('Refreshed');
                      },
                      onAddRecord: activeBox != null && activeBox.isOpen
                          ? () => _openEditor(palette)
                          : null,
                      onExportJson: activeBox != null && activeBox.isOpen
                          ? _exportBoxJson
                          : null,
                      onClearBox: activeBox != null &&
                              activeBox.isOpen &&
                              _controller.allEntries.isNotEmpty
                          ? () => _confirmClearBox(palette)
                          : null,
                    ),
                    if (!isWide)
                      MobileBoxBar(
                        boxes: _controller.boxes,
                        activeBoxName: activeBox?.name,
                        onSelectBox: _controller.selectBox,
                        palette: palette,
                        monospaceFontFamily: mono,
                      ),
                    Expanded(
                      child: Row(
                        children: [
                          if (isWide)
                            SidebarNavigator(
                              boxes: _controller.filteredBoxes,
                              totalBoxes: _controller.boxes.length,
                              totalRecords: _controller.totalEntriesAcrossBoxes,
                              activeBoxName: activeBox?.name,
                              searchQuery: _controller.boxSearchQuery,
                              onSearchChanged: _controller.setBoxSearchQuery,
                              onSelectBox: _controller.selectBox,
                              palette: palette,
                              monospaceFontFamily: mono,
                            ),
                          Expanded(
                            child: _buildWorkspace(
                              palette: palette,
                              isWide: isWide,
                              mono: mono,
                            ),
                          ),
                          if (isWide && _controller.inspectedEntry != null)
                            RecordInspectorPanel(
                              entry: _controller.inspectedEntry!,
                              boxName: activeBox?.name ?? '',
                              readOnly: widget.readOnly,
                              palette: palette,
                              monospaceFontFamily: mono,
                              dateFormat: widget.dateFormat,
                              onClose: () => _controller.inspectKey(null),
                              onCopyJson: () {
                                final e = _controller.inspectedEntry!;
                                _copyText(
                                  e.toPrettyJson(dateFormat: widget.dateFormat),
                                  'record "${e.keyLabel}"',
                                );
                              },
                              onCopyFieldValue: (label, val) => _copyText(
                                val is Map || val is List
                                    ? const JsonEncoder.withIndent('  ')
                                        .convert(
                                        HiveEntrySerializer.toJsonEncodable(
                                          val,
                                          dateFormat: widget.dateFormat,
                                        ),
                                      )
                                    : '$val',
                                '"$label"',
                              ),
                              onEdit: () => _openEditor(
                                palette,
                                entry: _controller.inspectedEntry,
                              ),
                              onDelete: () => _confirmDeleteEntries(
                                palette,
                                [_controller.inspectedEntry!.key],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildWorkspace({
    required HiveUiPalette palette,
    required bool isWide,
    required String mono,
  }) {
    final activeBox = _controller.activeBox;

    if (activeBox == null) {
      return HiveUiStatePanel(
        palette: palette,
        icon: Icons.storage_rounded,
        title: 'No Hive Boxes Registered',
        subtitle:
            'Pass open boxes via hiveBoxes or HiveUiBox.fromBox(...) to start inspecting data.',
      );
    }

    if (_controller.lastError != null) {
      return HiveUiStatePanel(
        palette: palette,
        icon: Icons.lock_outline_rounded,
        title: 'Box Unavailable',
        subtitle: _controller.lastError!,
        isError: true,
        actionLabel: 'Retry',
        actionIcon: Icons.refresh_rounded,
        onAction: _controller.refresh,
      );
    }

    final filtered = _controller.filteredEntries;
    final paged = _controller.pagedEntries;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilterActionBar(
          isWide: isWide,
          searchQuery: _controller.entrySearchQuery,
          searchColumn: _controller.searchColumn,
          sortColumn: _controller.sortColumn,
          sortAscending: _controller.sortAscending,
          allColumns: _controller.allColumns,
          visibleColumnsCount: _controller.visibleColumns.length,
          totalCount: _controller.allEntries.length,
          filteredCount: filtered.length,
          selectedCount: _controller.selectedKeys.length,
          readOnly: widget.readOnly,
          palette: palette,
          monospaceFontFamily: mono,
          onSearchChanged: _controller.setEntrySearchQuery,
          onSearchColumnChanged: _controller.setSearchColumn,
          onSortSelected: (col) => _controller.sortBy(col),
          onOpenColumnsDialog: () => _openColumnsDialog(palette),
          onCopySelected: () => _copyText(
            _controller.exportActiveBoxJson(onlyKeys: _controller.selectedKeys),
            '${_controller.selectedKeys.length} selected records',
          ),
          onDeleteSelected: () =>
              _confirmDeleteEntries(palette, _controller.selectedKeys),
          onClearSelection: _controller.clearSelection,
          onClearBox: () => _confirmClearBox(palette),
        ),
        Expanded(
          child: _controller.allEntries.isEmpty
              ? HiveUiStatePanel(
                  palette: palette,
                  icon: Icons.inbox_outlined,
                  title: '"${activeBox.name}" is empty',
                  subtitle:
                      'There are no records stored in this box yet. Add your first entry or write data from your app.',
                  actionLabel: widget.readOnly ? null : 'Add First Record',
                  actionIcon: Icons.add_rounded,
                  onAction: widget.readOnly ? null : () => _openEditor(palette),
                )
              : filtered.isEmpty
                  ? HiveUiStatePanel(
                      palette: palette,
                      icon: Icons.search_off_rounded,
                      title: 'No matching records',
                      subtitle:
                          'No entries matched "${_controller.entrySearchQuery}". Try broadening your search or clearing the filter.',
                      actionLabel: 'Clear Search',
                      actionIcon: Icons.filter_alt_off_rounded,
                      onAction: _controller.clearSearch,
                    )
                  : isWide
                      ? DesktopDataTable(
                          entries: paged,
                          columns: _controller.visibleColumns,
                          selectedKeys: _controller.selectedKeys,
                          inspectedKey: _controller.inspectedEntry?.key,
                          sortColumn: _controller.sortColumn,
                          sortAscending: _controller.sortAscending,
                          density: _controller.density,
                          pageIndex: _controller.pageIndex,
                          totalPages: _controller.totalPages,
                          pageSize: _controller.pageSize,
                          totalFilteredCount: filtered.length,
                          readOnly: widget.readOnly,
                          palette: palette,
                          monospaceFontFamily: mono,
                          columnTitleTextStyle: widget.columnTitleTextStyle ??
                              widget.theme?.columnTitleTextStyle,
                          rowTitleTextStyle: widget.rowTitleTextStyle ??
                              widget.theme?.rowTitleTextStyle,
                          dateFormat: widget.dateFormat,
                          onSort: (col) => _controller.sortBy(col),
                          onToggleSelectKey: _controller.toggleSelectKey,
                          onToggleSelectPage: _controller.toggleSelectPage,
                          onInspectEntry: (entry) =>
                              _controller.inspectKey(entry.key),
                          onCopyEntry: (entry) => _copyText(
                            entry.toPrettyJson(dateFormat: widget.dateFormat),
                            'record "${entry.keyLabel}"',
                          ),
                          onEditEntry: (entry) =>
                              _openEditor(palette, entry: entry),
                          onDeleteEntry: (entry) =>
                              _confirmDeleteEntries(palette, [entry.key]),
                          onPageChanged: _controller.setPageIndex,
                          onPageSizeChanged: _controller.setPageSize,
                        )
                      : MobileEntryList(
                          entries: paged,
                          selectedKeys: _controller.selectedKeys,
                          pageIndex: _controller.pageIndex,
                          totalPages: _controller.totalPages,
                          readOnly: widget.readOnly,
                          palette: palette,
                          monospaceFontFamily: mono,
                          dateFormat: widget.dateFormat,
                          onToggleSelectKey: _controller.toggleSelectKey,
                          onInspectEntry: (entry) =>
                              _openMobileInspectorSheet(palette, entry),
                          onCopyEntry: (entry) => _copyText(
                            entry.toPrettyJson(dateFormat: widget.dateFormat),
                            'record "${entry.keyLabel}"',
                          ),
                          onEditEntry: (entry) =>
                              _openEditor(palette, entry: entry),
                          onDeleteEntry: (entry) =>
                              _confirmDeleteEntries(palette, [entry.key]),
                          onPageChanged: _controller.setPageIndex,
                        ),
        ),
      ],
    );
  }
}
