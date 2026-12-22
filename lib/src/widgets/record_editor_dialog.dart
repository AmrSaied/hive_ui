import 'dart:convert';

import 'package:flutter/material.dart';

import '../core/hive_entry.dart';
import '../core/hive_ui_theme.dart';

/// Result returned by [RecordEditorDialog] when the user saves an added or
/// edited record.
class RecordEditorResult {
  /// Creates a [RecordEditorResult].
  const RecordEditorResult({
    required this.key,
    required this.value,
  });

  /// Key to store at (`null` requests auto-increment via `box.add`).
  final dynamic key;

  /// Parsed value (`Map<String, dynamic>`, primitive, `List`, or `null`).
  final dynamic value;
}

/// Type-aware modal dialog for creating new Hive entries or editing existing
/// structured objects, primitives, booleans, dates, or nested JSON payloads.
class RecordEditorDialog extends StatefulWidget {
  /// Creates a [RecordEditorDialog].
  const RecordEditorDialog({
    super.key,
    required this.boxName,
    required this.palette,
    required this.monospaceFontFamily,
    this.existingEntry,
    this.suggestedColumns = const <String>[],
    this.dateFormat,
  });

  /// Name of the target box.
  final String boxName;

  /// Active color palette.
  final HiveUiPalette palette;

  /// Monospace font family.
  final String monospaceFontFamily;

  /// Existing entry when editing, or `null` when adding a new record.
  final HiveEntry? existingEntry;

  /// Known columns from existing records in the box to pre-populate new rows.
  final List<String> suggestedColumns;

  /// Optional date formatting pattern.
  final String? dateFormat;

  @override
  State<RecordEditorDialog> createState() => _RecordEditorDialogState();
}

enum _EditorFieldKind { string, number, boolean, date, json, nullValue }

class _EditableFieldRow {
  _EditableFieldRow({
    required this.name,
    required this.kind,
    required String initialText,
    required this.boolValue,
  }) : controller = TextEditingController(text: initialText);

  final String name;
  _EditorFieldKind kind;
  final TextEditingController controller;
  bool boolValue;

  void dispose() => controller.dispose();
}

class _RecordEditorDialogState extends State<RecordEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _keyController;
  late final TextEditingController _rawJsonController;
  late final TextEditingController _newFieldNameController;
  final List<_EditableFieldRow> _fieldRows = <_EditableFieldRow>[];

  bool _isJsonMode = false;
  bool _isStructuredMode = true;
  String? _validationError;

  bool get _isEditing => widget.existingEntry != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingEntry;

    _keyController = TextEditingController(
      text: existing?.keyLabel ?? '',
    );
    _newFieldNameController = TextEditingController();

    if (existing != null) {
      _isStructuredMode = existing.isStructuredObject;
      if (existing.isStructuredObject) {
        for (final pair in existing.fields.entries) {
          _fieldRows.add(_rowFromValue(pair.key, pair.value));
        }
      } else {
        _fieldRows.add(_rowFromValue('value', existing.normalizedValue));
      }
      _rawJsonController = TextEditingController(
        text: existing.toPrettyJson(dateFormat: widget.dateFormat),
      );
    } else {
      final cols = widget.suggestedColumns
          .where((c) => c != 'value')
          .toList(growable: false);
      if (cols.isNotEmpty) {
        _isStructuredMode = true;
        for (final col in cols) {
          final isId = col.toLowerCase() == 'id';
          _fieldRows.add(
            _EditableFieldRow(
              name: col,
              kind: _EditorFieldKind.string,
              initialText: isId ? HiveEntrySerializer.generateId() : '',
              boolValue: false,
            ),
          );
        }
      } else {
        _isStructuredMode = false;
        _fieldRows.add(
          _EditableFieldRow(
            name: 'value',
            kind: _EditorFieldKind.string,
            initialText: '',
            boolValue: false,
          ),
        );
      }
      _rawJsonController = TextEditingController(
        text: const JsonEncoder.withIndent('  ').convert(
          _isStructuredMode
              ? {for (final r in _fieldRows) r.name: r.controller.text}
              : '',
        ),
      );
    }
  }

  _EditableFieldRow _rowFromValue(String name, dynamic value) {
    final detected = HiveEntrySerializer.detectType(value);
    switch (detected) {
      case HiveValueType.boolean:
        return _EditableFieldRow(
          name: name,
          kind: _EditorFieldKind.boolean,
          initialText: value.toString(),
          boolValue: value == true,
        );
      case HiveValueType.number:
        return _EditableFieldRow(
          name: name,
          kind: _EditorFieldKind.number,
          initialText: value.toString(),
          boolValue: false,
        );
      case HiveValueType.dateTime:
        final formatted = value is DateTime
            ? HiveEntrySerializer.formatDateTime(
                value,
                pattern: widget.dateFormat,
              )
            : value.toString();
        return _EditableFieldRow(
          name: name,
          kind: _EditorFieldKind.date,
          initialText: formatted,
          boolValue: false,
        );
      case HiveValueType.object:
      case HiveValueType.list:
        return _EditableFieldRow(
          name: name,
          kind: _EditorFieldKind.json,
          initialText: const JsonEncoder.withIndent('  ').convert(
            HiveEntrySerializer.toJsonEncodable(
              value,
              dateFormat: widget.dateFormat,
            ),
          ),
          boolValue: false,
        );
      case HiveValueType.nullValue:
        return _EditableFieldRow(
          name: name,
          kind: _EditorFieldKind.nullValue,
          initialText: '',
          boolValue: false,
        );
      case HiveValueType.string:
        return _EditableFieldRow(
          name: name,
          kind: _EditorFieldKind.string,
          initialText: value.toString(),
          boolValue: false,
        );
    }
  }

  @override
  void dispose() {
    _keyController.dispose();
    _rawJsonController.dispose();
    _newFieldNameController.dispose();
    for (final row in _fieldRows) {
      row.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;

    return Dialog(
      backgroundColor: p.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: p.border),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 680),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: p.primarySoft,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(
                        _isEditing
                            ? Icons.edit_note_rounded
                            : Icons.add_box_outlined,
                        size: 19,
                        color: p.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isEditing ? 'Edit Record' : 'Add Record',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                          ),
                          Text(
                            widget.boxName,
                            style: TextStyle(fontSize: 12, color: p.textMuted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close dialog',
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(Icons.close_rounded, color: p.textSecondary),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: p.border),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _keyController,
                        enabled: !_isEditing,
                        style: TextStyle(
                          fontFamily: widget.monospaceFontFamily,
                          fontSize: 13.5,
                          color: _isEditing ? p.textMuted : p.textPrimary,
                        ),
                        decoration: InputDecoration(
                          labelText: _isEditing
                              ? 'Key (immutable)'
                              : 'Key (optional — blank for auto key)',
                          labelStyle:
                              TextStyle(fontSize: 12.5, color: p.textSecondary),
                          filled: true,
                          fillColor: p.surfaceElevated,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(9),
                            borderSide: BorderSide(color: p.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(9),
                            borderSide: BorderSide(color: p.border),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment<bool>(
                          value: false,
                          label: Text('Form', style: TextStyle(fontSize: 12)),
                        ),
                        ButtonSegment<bool>(
                          value: true,
                          label: Text('JSON', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                      selected: <bool>{_isJsonMode},
                      onSelectionChanged: (set) {
                        final toJsonMode = set.first;
                        if (toJsonMode == _isJsonMode) return;
                        if (toJsonMode) {
                          final built = _tryBuildFormValue();
                          if (built != null) {
                            _rawJsonController.text =
                                const JsonEncoder.withIndent('  ').convert(
                              HiveEntrySerializer.toJsonEncodable(
                                built,
                                dateFormat: widget.dateFormat,
                              ),
                            );
                          }
                        }
                        setState(() {
                          _validationError = null;
                          _isJsonMode = toJsonMode;
                        });
                      },
                    ),
                  ],
                ),
              ),
              if (_validationError != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: p.dangerSoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _validationError!,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: p.danger,
                      ),
                    ),
                  ),
                ),
              Flexible(
                child: _isJsonMode ? _buildJsonEditor(p) : _buildFormEditor(p),
              ),
              Divider(height: 1, color: p.border),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        'Cancel',
                        style: TextStyle(color: p.textSecondary),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: _handleSave,
                      style: FilledButton.styleFrom(
                        backgroundColor: p.primary,
                        foregroundColor: p.onPrimary,
                        minimumSize: const Size(0, 42),
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: Text(_isEditing ? 'Save Changes' : 'Add Record'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildJsonEditor(HiveUiPalette p) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
      child: TextFormField(
        controller: _rawJsonController,
        maxLines: null,
        expands: true,
        textAlignVertical: TextAlignVertical.top,
        style: TextStyle(
          fontFamily: widget.monospaceFontFamily,
          fontSize: 13,
          height: 1.5,
          color: p.textPrimary,
        ),
        decoration: InputDecoration(
          hintText: '{"id": "101", "name": "Example"}',
          hintStyle: TextStyle(color: p.textMuted),
          filled: true,
          fillColor: p.codeBg,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: p.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: p.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: p.primary, width: 1.5),
          ),
        ),
      ),
    );
  }

  Widget _buildFormEditor(HiveUiPalette p) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ..._fieldRows.map((row) => _buildFieldInputCard(row, p)),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: TextField(
                    controller: _newFieldNameController,
                    style: TextStyle(fontSize: 13, color: p.textPrimary),
                    decoration: InputDecoration(
                      hintText: 'Add custom field name...',
                      hintStyle: TextStyle(fontSize: 13, color: p.textMuted),
                      filled: true,
                      fillColor: p.surfaceElevated,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(9),
                        borderSide: BorderSide(color: p.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(9),
                        borderSide: BorderSide(color: p.primary),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: _addCustomField,
                style: OutlinedButton.styleFrom(
                  foregroundColor: p.primary,
                  side: BorderSide(color: p.primary.withValues(alpha: 0.45)),
                  minimumSize: const Size(0, 40),
                ),
                icon: const Icon(Icons.add_rounded, size: 17),
                label: const Text('Add Field'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFieldInputCard(_EditableFieldRow row, HiveUiPalette p) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  row.name,
                  style: TextStyle(
                    fontFamily: widget.monospaceFontFamily,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
              ),
              DropdownButtonHideUnderline(
                child: DropdownButton<_EditorFieldKind>(
                  value: row.kind,
                  dropdownColor: p.surface,
                  isDense: true,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.primary,
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: _EditorFieldKind.string,
                      child: Text('String'),
                    ),
                    DropdownMenuItem(
                      value: _EditorFieldKind.number,
                      child: Text('Number'),
                    ),
                    DropdownMenuItem(
                      value: _EditorFieldKind.boolean,
                      child: Text('Boolean'),
                    ),
                    DropdownMenuItem(
                      value: _EditorFieldKind.date,
                      child: Text('Date'),
                    ),
                    DropdownMenuItem(
                      value: _EditorFieldKind.json,
                      child: Text('JSON'),
                    ),
                    DropdownMenuItem(
                      value: _EditorFieldKind.nullValue,
                      child: Text('Null'),
                    ),
                  ],
                  onChanged: (next) {
                    if (next == null) return;
                    setState(() => row.kind = next);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (row.kind == _EditorFieldKind.boolean)
            Row(
              children: [
                Switch(
                  value: row.boolValue,
                  activeTrackColor: p.primary,
                  onChanged: (v) => setState(() => row.boolValue = v),
                ),
                const SizedBox(width: 8),
                Text(
                  row.boolValue ? 'true' : 'false',
                  style: TextStyle(
                    fontFamily: widget.monospaceFontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: row.boolValue ? p.success : p.danger,
                  ),
                ),
              ],
            )
          else if (row.kind == _EditorFieldKind.nullValue)
            Text(
              'Stored as null',
              style: TextStyle(
                fontFamily: widget.monospaceFontFamily,
                fontSize: 12.5,
                fontStyle: FontStyle.italic,
                color: p.textMuted,
              ),
            )
          else
            TextFormField(
              controller: row.controller,
              readOnly: row.kind == _EditorFieldKind.date,
              maxLines: row.kind == _EditorFieldKind.json ? 4 : 1,
              keyboardType: row.kind == _EditorFieldKind.number
                  ? const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    )
                  : TextInputType.text,
              onTap: row.kind == _EditorFieldKind.date
                  ? () => _pickDate(row)
                  : null,
              style: TextStyle(
                fontFamily: row.kind == _EditorFieldKind.string
                    ? null
                    : widget.monospaceFontFamily,
                fontSize: 13,
                color: p.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: row.kind == _EditorFieldKind.date
                    ? 'Tap to pick date'
                    : (row.kind == _EditorFieldKind.json
                        ? '{"nested": true} or [1, 2]'
                        : 'Enter ${row.name}'),
                hintStyle: TextStyle(color: p.textMuted, fontSize: 12.5),
                suffixIcon: row.kind == _EditorFieldKind.date
                    ? Icon(Icons.calendar_today_rounded,
                        size: 16, color: p.primary)
                    : null,
                filled: true,
                fillColor: p.surface,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 9,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: p.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: p.primary, width: 1.5),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _addCustomField() {
    final name = _newFieldNameController.text.trim();
    if (name.isEmpty) return;
    if (_fieldRows.any((r) => r.name == name)) {
      setState(() => _validationError = 'Field "$name" already exists.');
      return;
    }
    setState(() {
      _validationError = null;
      _isStructuredMode = true;
      _fieldRows.add(
        _EditableFieldRow(
          name: name,
          kind: _EditorFieldKind.string,
          initialText: '',
          boolValue: false,
        ),
      );
      _newFieldNameController.clear();
    });
  }

  Future<void> _pickDate(_EditableFieldRow row) async {
    final parsed = DateTime.tryParse(row.controller.text.replaceAll('/', '-'));
    final initial = parsed ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1970),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() {
        row.controller.text = HiveEntrySerializer.formatDateTime(
          picked,
          pattern: widget.dateFormat,
        );
      });
    }
  }

  dynamic _tryBuildFormValue() {
    try {
      if (!_isStructuredMode && _fieldRows.length == 1) {
        return _parseFieldRow(_fieldRows.first);
      }
      final map = <String, dynamic>{};
      for (final row in _fieldRows) {
        map[row.name] = _parseFieldRow(row);
      }
      return map;
    } catch (e) {
      setState(() =>
          _validationError = e.toString().replaceFirst('Exception: ', ''));
      return null;
    }
  }

  dynamic _parseFieldRow(_EditableFieldRow row) {
    switch (row.kind) {
      case _EditorFieldKind.string:
      case _EditorFieldKind.date:
        return row.controller.text;
      case _EditorFieldKind.boolean:
        return row.boolValue;
      case _EditorFieldKind.nullValue:
        return null;
      case _EditorFieldKind.number:
        final trimmed = row.controller.text.trim();
        final parsed = num.tryParse(trimmed);
        if (parsed == null) {
          throw Exception('Field "${row.name}" must be a valid number.');
        }
        return parsed;
      case _EditorFieldKind.json:
        try {
          return jsonDecode(row.controller.text);
        } catch (_) {
          throw Exception('Field "${row.name}" must contain valid JSON.');
        }
    }
  }

  void _handleSave() {
    setState(() => _validationError = null);

    dynamic parsedValue;
    if (_isJsonMode) {
      try {
        parsedValue = jsonDecode(_rawJsonController.text);
      } catch (e) {
        setState(() => _validationError = 'Invalid JSON payload: $e');
        return;
      }
    } else {
      parsedValue = _tryBuildFormValue();
      if (_validationError != null) return;
    }

    dynamic finalKey;
    if (_isEditing) {
      finalKey = widget.existingEntry!.key;
    } else {
      final rawKey = _keyController.text.trim();
      if (rawKey.isEmpty) {
        finalKey = null;
      } else {
        finalKey = int.tryParse(rawKey) ?? rawKey;
      }
    }

    Navigator.pop(
      context,
      RecordEditorResult(key: finalKey, value: parsedValue),
    );
  }
}
