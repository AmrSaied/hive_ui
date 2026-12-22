import 'package:flutter/material.dart';

import '../core/hive_ui_theme.dart';

/// Dialog allowing the user to toggle which columns are shown in the desktop
/// data table.
class ColumnsSelectorDialog extends StatefulWidget {
  /// Creates a [ColumnsSelectorDialog].
  const ColumnsSelectorDialog({
    super.key,
    required this.allColumns,
    required this.selectedColumns,
    required this.palette,
  });

  /// All available columns in the active box.
  final List<String> allColumns;

  /// Currently visible columns.
  final List<String> selectedColumns;

  /// Active color palette.
  final HiveUiPalette palette;

  @override
  State<ColumnsSelectorDialog> createState() => _ColumnsSelectorDialogState();
}

class _ColumnsSelectorDialogState extends State<ColumnsSelectorDialog> {
  late Set<String> _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.selectedColumns.toSet();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;

    return Dialog(
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: p.border),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 520),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 12, 14),
              child: Row(
                children: [
                  Icon(Icons.view_column_rounded, size: 20, color: p.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Visible Columns',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() => _selected = widget.allColumns.toSet());
                    },
                    child: Text(
                      'Select All',
                      style: TextStyle(
                        color: p.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: p.border),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 6),
                itemCount: widget.allColumns.length,
                itemBuilder: (context, index) {
                  final column = widget.allColumns[index];
                  final checked = _selected.contains(column);
                  return CheckboxListTile(
                    value: checked,
                    activeColor: p.primary,
                    checkColor: p.onPrimary,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(
                      column,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: p.textPrimary,
                      ),
                    ),
                    onChanged: (value) {
                      setState(() {
                        if (value == true) {
                          _selected.add(column);
                        } else if (_selected.length > 1) {
                          _selected.remove(column);
                        }
                      });
                    },
                  );
                },
              ),
            ),
            Divider(height: 1, color: p.border),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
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
                  FilledButton(
                    onPressed: () => Navigator.pop(
                      context,
                      widget.allColumns
                          .where(_selected.contains)
                          .toList(growable: false),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: p.primary,
                      foregroundColor: p.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(9),
                      ),
                    ),
                    child: const Text('Apply'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
