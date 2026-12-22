import 'package:flutter/material.dart';

import '../core/hive_entry.dart';
import '../core/hive_ui_theme.dart';
import 'value_badge.dart';

/// Structured record inspector displaying an expandable nested JSON tree view
/// and a pretty-printed raw JSON tab, with quick Copy, Edit, and Delete actions.
///
/// Rendered as a right-hand side drawer on desktop (`>= 840px`) and inside a
/// scrollable modal bottom sheet on phone viewports.
class RecordInspectorPanel extends StatefulWidget {
  /// Creates a [RecordInspectorPanel].
  const RecordInspectorPanel({
    super.key,
    required this.entry,
    required this.boxName,
    required this.readOnly,
    required this.palette,
    required this.monospaceFontFamily,
    this.dateFormat,
    required this.onClose,
    required this.onCopyJson,
    required this.onCopyFieldValue,
    required this.onEdit,
    required this.onDelete,
    this.isBottomSheet = false,
  });

  /// Entry currently inspected.
  final HiveEntry entry;

  /// Parent box name.
  final String boxName;

  /// Whether edit/delete actions are disabled.
  final bool readOnly;

  /// Active color palette.
  final HiveUiPalette palette;

  /// Monospace font family.
  final String monospaceFontFamily;

  /// Optional date formatting pattern.
  final String? dateFormat;

  /// Closes the panel or sheet.
  final VoidCallback onClose;

  /// Copies the entire record as pretty JSON.
  final VoidCallback onCopyJson;

  /// Copies an individual field's value.
  final void Function(String fieldLabel, dynamic value) onCopyFieldValue;

  /// Opens the record editor.
  final VoidCallback onEdit;

  /// Deletes the record.
  final VoidCallback onDelete;

  /// Adjusts framing for a modal bottom sheet when `true`.
  final bool isBottomSheet;

  @override
  State<RecordInspectorPanel> createState() => _RecordInspectorPanelState();
}

class _RecordInspectorPanelState extends State<RecordInspectorPanel> {
  int _activeTab = 0;

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final entry = widget.entry;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.isBottomSheet) ...[
          const SizedBox(height: 10),
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: p.borderStrong,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.boxName,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                        color: p.textMuted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Flexible(
                          child: KeyPillBadge(
                            keyLabel: entry.keyLabel,
                            palette: p,
                            monospaceFontFamily: widget.monospaceFontFamily,
                            highlighted: true,
                          ),
                        ),
                        const SizedBox(width: 8),
                        TypeChip(type: entry.valueType, palette: p),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Close inspector',
                onPressed: widget.onClose,
                icon: Icon(Icons.close_rounded, color: p.textSecondary),
              ),
            ],
          ),
        ),
        if (entry.isFallbackString)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: p.warningSoft,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline_rounded, size: 16, color: p.warning),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Displayed via toString(). Add toJson/fromJson on this model for structured field editing.',
                    style: TextStyle(fontSize: 12, color: p.textPrimary),
                  ),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: _SegmentButton(
                  label: 'Fields Tree',
                  icon: Icons.account_tree_outlined,
                  selected: _activeTab == 0,
                  palette: p,
                  onTap: () => setState(() => _activeTab = 0),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SegmentButton(
                  label: 'Raw JSON',
                  icon: Icons.code_rounded,
                  selected: _activeTab == 1,
                  palette: p,
                  onTap: () => setState(() => _activeTab = 1),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Divider(height: 1, color: p.border),
        Expanded(
          child: _activeTab == 0
              ? _buildTreeTab(p, entry)
              : _buildRawJsonTab(p, entry),
        ),
        Divider(height: 1, color: p.border),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            children: [
              OutlinedButton.icon(
                onPressed: widget.onCopyJson,
                style: OutlinedButton.styleFrom(
                  foregroundColor: p.textPrimary,
                  side: BorderSide(color: p.borderStrong),
                  minimumSize: const Size(0, 40),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: const Text('Copy JSON'),
              ),
              if (!widget.readOnly)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OutlinedButton.icon(
                      onPressed: widget.onDelete,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: p.danger,
                        side:
                            BorderSide(color: p.danger.withValues(alpha: 0.4)),
                        minimumSize: const Size(0, 40),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(9),
                        ),
                      ),
                      icon: const Icon(Icons.delete_outline_rounded, size: 16),
                      label: const Text('Delete'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: widget.onEdit,
                      style: FilledButton.styleFrom(
                        backgroundColor: p.primary,
                        foregroundColor: p.onPrimary,
                        minimumSize: const Size(0, 40),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(9),
                        ),
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text('Edit'),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );

    if (widget.isBottomSheet) {
      return SafeArea(child: content);
    }

    return Container(
      width: 390,
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(left: BorderSide(color: p.border)),
      ),
      child: content,
    );
  }

  Widget _buildTreeTab(HiveUiPalette p, HiveEntry entry) {
    final fields = entry.fields.entries.toList(growable: false);
    if (fields.isEmpty) {
      return Center(
        child: Text(
          'Empty object {}',
          style: TextStyle(fontSize: 13.5, color: p.textMuted),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: fields.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final pair = fields[index];
        return _JsonNodeTile(
          label: pair.key,
          value: pair.value,
          palette: p,
          monospaceFontFamily: widget.monospaceFontFamily,
          dateFormat: widget.dateFormat,
          onCopy: widget.onCopyFieldValue,
        );
      },
    );
  }

  Widget _buildRawJsonTab(HiveUiPalette p, HiveEntry entry) {
    final pretty = entry.toPrettyJson(dateFormat: widget.dateFormat);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: p.codeBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: p.border),
        ),
        child: SelectableText(
          pretty,
          style: TextStyle(
            fontFamily: widget.monospaceFontFamily,
            fontSize: 12.5,
            height: 1.55,
            color: p.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final HiveUiPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 36,
          decoration: BoxDecoration(
            color: selected ? palette.primarySoft : palette.surfaceElevated,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: selected
                  ? palette.primary.withValues(alpha: 0.45)
                  : palette.border,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: selected ? palette.primary : palette.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: selected ? palette.primary : palette.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JsonNodeTile extends StatefulWidget {
  const _JsonNodeTile({
    required this.label,
    required this.value,
    required this.palette,
    required this.monospaceFontFamily,
    required this.onCopy,
    this.dateFormat,
    this.depth = 0,
  });

  final String label;
  final dynamic value;
  final HiveUiPalette palette;
  final String monospaceFontFamily;
  final String? dateFormat;
  final void Function(String fieldLabel, dynamic value) onCopy;
  final int depth;

  @override
  State<_JsonNodeTile> createState() => _JsonNodeTileState();
}

class _JsonNodeTileState extends State<_JsonNodeTile> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final val = widget.value;
    final isNestedMap = val is Map && val.isNotEmpty;
    final isNestedList = val is List && val.isNotEmpty;
    final expandable = isNestedMap || isNestedList;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: widget.depth == 0 ? p.surfaceElevated : p.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (expandable)
                InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => setState(() => _expanded = !_expanded),
                  child: Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Icon(
                      _expanded
                          ? Icons.keyboard_arrow_down_rounded
                          : Icons.keyboard_arrow_right_rounded,
                      size: 18,
                      color: p.textSecondary,
                    ),
                  ),
                ),
              Expanded(
                child: Text(
                  widget.label,
                  style: TextStyle(
                    fontFamily: widget.monospaceFontFamily,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
              ),
              if (expandable) ...[
                ValuePreviewBadge(
                  value: val,
                  palette: p,
                  dateFormat: widget.dateFormat,
                  monospaceFontFamily: widget.monospaceFontFamily,
                ),
                const SizedBox(width: 4),
              ],
              Tooltip(
                message: 'Copy "${widget.label}"',
                child: InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => widget.onCopy(widget.label, val),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      Icons.copy_rounded,
                      size: 14,
                      color: p.textMuted,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (!expandable) ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: ValuePreviewBadge(
                value: val,
                palette: p,
                dateFormat: widget.dateFormat,
                monospaceFontFamily: widget.monospaceFontFamily,
                maxWidth: double.infinity,
              ),
            ),
          ] else if (_expanded) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(left: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: isNestedMap
                    ? val.entries
                        .map(
                          (e) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: _JsonNodeTile(
                              label: e.key.toString(),
                              value: e.value,
                              palette: p,
                              monospaceFontFamily: widget.monospaceFontFamily,
                              dateFormat: widget.dateFormat,
                              onCopy: widget.onCopy,
                              depth: widget.depth + 1,
                            ),
                          ),
                        )
                        .toList(growable: false)
                    : List<Widget>.generate(
                        (val as List).length,
                        (i) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: _JsonNodeTile(
                            label: '[$i]',
                            value: val[i],
                            palette: p,
                            monospaceFontFamily: widget.monospaceFontFamily,
                            dateFormat: widget.dateFormat,
                            onCopy: widget.onCopy,
                            depth: widget.depth + 1,
                          ),
                        ),
                      ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
