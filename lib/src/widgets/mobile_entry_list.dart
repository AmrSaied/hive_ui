import 'package:flutter/material.dart';

import '../core/hive_entry.dart';
import '../core/hive_ui_theme.dart';
import 'value_badge.dart';

/// Scannable card-based entry list designed for phone viewports (`< 840px`)
/// with zero horizontal overflow, clear key & type badges, and touch-friendly
/// actions.
class MobileEntryList extends StatelessWidget {
  /// Creates a [MobileEntryList].
  const MobileEntryList({
    super.key,
    required this.entries,
    required this.selectedKeys,
    required this.pageIndex,
    required this.totalPages,
    required this.readOnly,
    required this.palette,
    required this.monospaceFontFamily,
    this.dateFormat,
    required this.onToggleSelectKey,
    required this.onInspectEntry,
    required this.onCopyEntry,
    required this.onEditEntry,
    required this.onDeleteEntry,
    required this.onPageChanged,
  });

  /// Entries for the current page.
  final List<HiveEntry> entries;

  /// Selected entry keys.
  final Set<dynamic> selectedKeys;

  /// Current zero-based page index.
  final int pageIndex;

  /// Total page count.
  final int totalPages;

  /// Whether edit/delete actions are disabled.
  final bool readOnly;

  /// Active color palette.
  final HiveUiPalette palette;

  /// Monospace font family.
  final String monospaceFontFamily;

  /// Optional date formatting pattern.
  final String? dateFormat;

  /// Toggles selection for a key.
  final ValueChanged<dynamic> onToggleSelectKey;

  /// Opens the bottom-sheet record inspector.
  final ValueChanged<HiveEntry> onInspectEntry;

  /// Copies the record as JSON.
  final ValueChanged<HiveEntry> onCopyEntry;

  /// Opens the record editor dialog.
  final ValueChanged<HiveEntry> onEditEntry;

  /// Deletes the record with confirmation.
  final ValueChanged<HiveEntry> onDeleteEntry;

  /// Changes the current page index.
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    final p = palette;

    return Column(
      children: [
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
            itemCount: entries.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final entry = entries[index];
              final isSelected = selectedKeys.contains(entry.key);
              return _MobileRecordCard(
                entry: entry,
                isSelected: isSelected,
                readOnly: readOnly,
                palette: p,
                monospaceFontFamily: monospaceFontFamily,
                dateFormat: dateFormat,
                onToggleSelect: () => onToggleSelectKey(entry.key),
                onInspect: () => onInspectEntry(entry),
                onCopy: () => onCopyEntry(entry),
                onEdit: () => onEditEntry(entry),
                onDelete: () => onDeleteEntry(entry),
              );
            },
          ),
        ),
        if (totalPages > 1)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: p.surface,
              border: Border(top: BorderSide(color: p.border)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  onPressed:
                      pageIndex > 0 ? () => onPageChanged(pageIndex - 1) : null,
                  icon: const Icon(Icons.chevron_left_rounded, size: 18),
                  label: const Text('Prev'),
                ),
                Text(
                  'Page ${pageIndex + 1} of $totalPages',
                  style: TextStyle(
                    fontFamily: monospaceFontFamily,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: p.textSecondary,
                  ),
                ),
                TextButton.icon(
                  onPressed: pageIndex + 1 < totalPages
                      ? () => onPageChanged(pageIndex + 1)
                      : null,
                  icon: const Icon(Icons.chevron_right_rounded, size: 18),
                  iconAlignment: IconAlignment.end,
                  label: const Text('Next'),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _MobileRecordCard extends StatelessWidget {
  const _MobileRecordCard({
    required this.entry,
    required this.isSelected,
    required this.readOnly,
    required this.palette,
    required this.monospaceFontFamily,
    required this.onToggleSelect,
    required this.onInspect,
    required this.onCopy,
    required this.onEdit,
    required this.onDelete,
    this.dateFormat,
  });

  final HiveEntry entry;
  final bool isSelected;
  final bool readOnly;
  final HiveUiPalette palette;
  final String monospaceFontFamily;
  final String? dateFormat;
  final VoidCallback onToggleSelect;
  final VoidCallback onInspect;
  final VoidCallback onCopy;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final previewFields = entry.fields.entries.take(4).toList(growable: false);
    final hiddenFieldCount = entry.fields.length - previewFields.length;

    return Semantics(
      button: true,
      label: 'Inspect record ${entry.keyLabel}',
      child: Material(
        color: isSelected ? p.selectedRow : p.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onInspect,
          onLongPress: onToggleSelect,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? p.primary : p.border,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Checkbox(
                        value: isSelected,
                        activeColor: p.primary,
                        checkColor: p.onPrimary,
                        side: BorderSide(color: p.borderStrong),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        onChanged: (_) => onToggleSelect(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: KeyPillBadge(
                        keyLabel: entry.keyLabel,
                        palette: p,
                        monospaceFontFamily: monospaceFontFamily,
                        highlighted: isSelected,
                      ),
                    ),
                    const SizedBox(width: 6),
                    TypeChip(
                      type: entry.valueType,
                      palette: p,
                      labelOverride: entry.isStructuredObject
                          ? '${entry.fields.length} fields'
                          : null,
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Copy record JSON',
                      visualDensity: VisualDensity.compact,
                      constraints:
                          const BoxConstraints(minWidth: 36, minHeight: 36),
                      icon: Icon(
                        Icons.copy_rounded,
                        size: 16,
                        color: p.textSecondary,
                      ),
                      onPressed: onCopy,
                    ),
                    if (!readOnly)
                      IconButton(
                        tooltip: 'Edit record',
                        visualDensity: VisualDensity.compact,
                        constraints:
                            const BoxConstraints(minWidth: 36, minHeight: 36),
                        icon: Icon(
                          Icons.edit_outlined,
                          size: 17,
                          color: p.textSecondary,
                        ),
                        onPressed: onEdit,
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Divider(height: 1, color: p.border),
                const SizedBox(height: 10),
                ...previewFields.map(
                  (pair) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 96,
                          child: Text(
                            pair.key,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: p.textMuted,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: ValuePreviewBadge(
                              value: pair.value,
                              palette: p,
                              dateFormat: dateFormat,
                              monospaceFontFamily: monospaceFontFamily,
                              maxWidth: double.infinity,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: hiddenFieldCount > 0
                          ? Text(
                              '+$hiddenFieldCount more',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: p.primary,
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    if (!readOnly)
                      InkWell(
                        borderRadius: BorderRadius.circular(6),
                        onTap: onDelete,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.delete_outline_rounded,
                                size: 14,
                                color: p.danger,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Delete',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: p.danger,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(width: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Inspect',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: p.primary,
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 16,
                          color: p.primary,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
