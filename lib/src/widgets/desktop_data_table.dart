import 'package:flutter/material.dart';

import '../core/hive_entry.dart';
import '../core/hive_ui_theme.dart';
import 'value_badge.dart';

/// Responsive desktop data table with sortable column headers, row hover
/// feedback, inline quick actions, multi-selection, and pagination footer.
class DesktopDataTable extends StatefulWidget {
  /// Creates a [DesktopDataTable].
  const DesktopDataTable({
    super.key,
    required this.entries,
    required this.columns,
    required this.selectedKeys,
    required this.inspectedKey,
    required this.sortColumn,
    required this.sortAscending,
    required this.density,
    required this.pageIndex,
    required this.totalPages,
    required this.pageSize,
    required this.totalFilteredCount,
    required this.readOnly,
    required this.palette,
    required this.monospaceFontFamily,
    this.columnTitleTextStyle,
    this.rowTitleTextStyle,
    this.dateFormat,
    required this.onSort,
    required this.onToggleSelectKey,
    required this.onToggleSelectPage,
    required this.onInspectEntry,
    required this.onCopyEntry,
    required this.onEditEntry,
    required this.onDeleteEntry,
    required this.onPageChanged,
    required this.onPageSizeChanged,
  });

  /// Entries visible on the current page.
  final List<HiveEntry> entries;

  /// Visible data columns.
  final List<String> columns;

  /// Currently checked entry keys.
  final Set<dynamic> selectedKeys;

  /// Key currently open in the side inspector drawer.
  final dynamic inspectedKey;

  /// Active sort column (`'__key__'` or column name).
  final String? sortColumn;

  /// Sort order direction.
  final bool sortAscending;

  /// Compact vs comfortable density.
  final HiveUiDensity density;

  /// Current zero-based page index.
  final int pageIndex;

  /// Total page count.
  final int totalPages;

  /// Current rows-per-page setting.
  final int pageSize;

  /// Total entries matching active filters.
  final int totalFilteredCount;

  /// Whether edit/delete buttons are hidden.
  final bool readOnly;

  /// Active color palette.
  final HiveUiPalette palette;

  /// Monospace font family.
  final String monospaceFontFamily;

  /// Optional override for column header text style.
  final TextStyle? columnTitleTextStyle;

  /// Optional override for cell value text style.
  final TextStyle? rowTitleTextStyle;

  /// Optional date formatting pattern.
  final String? dateFormat;

  /// Invoked when clicking a sortable column header.
  final ValueChanged<String> onSort;

  /// Toggles selection for a single entry key.
  final ValueChanged<dynamic> onToggleSelectKey;

  /// Toggles selection for all rows on the current page.
  final ValueChanged<bool> onToggleSelectPage;

  /// Opens the entry in the side inspector drawer.
  final ValueChanged<HiveEntry> onInspectEntry;

  /// Copies the entry as pretty JSON.
  final ValueChanged<HiveEntry> onCopyEntry;

  /// Opens the edit dialog for the entry.
  final ValueChanged<HiveEntry> onEditEntry;

  /// Deletes the entry after confirmation.
  final ValueChanged<HiveEntry> onDeleteEntry;

  /// Changes the current page index.
  final ValueChanged<int> onPageChanged;

  /// Changes the rows-per-page size.
  final ValueChanged<int> onPageSizeChanged;

  @override
  State<DesktopDataTable> createState() => _DesktopDataTableState();
}

class _DesktopDataTableState extends State<DesktopDataTable> {
  final ScrollController _verticalController = ScrollController();
  final ScrollController _horizontalController = ScrollController();

  @override
  void dispose() {
    _verticalController.dispose();
    _horizontalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final isCompact = widget.density == HiveUiDensity.compact;
    final rowHeight = isCompact ? 42.0 : 52.0;
    final headerHeight = isCompact ? 40.0 : 44.0;

    final allPageSelected = widget.entries.isNotEmpty &&
        widget.entries.every((e) => widget.selectedKeys.contains(e.key));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Scrollbar(
                  controller: _horizontalController,
                  thumbVisibility: true,
                  child: SingleChildScrollView(
                    controller: _horizontalController,
                    scrollDirection: Axis.horizontal,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: constraints.maxWidth,
                      ),
                      child: Scrollbar(
                        controller: _verticalController,
                        thumbVisibility: true,
                        child: SingleChildScrollView(
                          controller: _verticalController,
                          child: DataTable(
                            showCheckboxColumn: false,
                            headingRowHeight: headerHeight,
                            dataRowMinHeight: rowHeight,
                            dataRowMaxHeight: rowHeight + 4,
                            horizontalMargin: 14,
                            columnSpacing: isCompact ? 18 : 24,
                            dividerThickness: 0.7,
                            headingRowColor: WidgetStateProperty.all(
                              p.surfaceElevated,
                            ),
                            border: TableBorder(
                              horizontalInside: BorderSide(
                                color: p.border,
                                width: 0.8,
                              ),
                            ),
                            columns: [
                              DataColumn(
                                label: SizedBox(
                                  width: 28,
                                  child: Checkbox(
                                    value: allPageSelected,
                                    activeColor: p.primary,
                                    checkColor: p.onPrimary,
                                    side: BorderSide(color: p.borderStrong),
                                    onChanged: (v) =>
                                        widget.onToggleSelectPage(v == true),
                                  ),
                                ),
                              ),
                              DataColumn(
                                label: _SortableHeader(
                                  label: 'KEY',
                                  isSorted: widget.sortColumn == '__key__',
                                  ascending: widget.sortAscending,
                                  palette: p,
                                  style: widget.columnTitleTextStyle,
                                  onTap: () => widget.onSort('__key__'),
                                ),
                              ),
                              ...widget.columns.map(
                                (col) => DataColumn(
                                  label: _SortableHeader(
                                    label: col,
                                    isSorted: widget.sortColumn == col,
                                    ascending: widget.sortAscending,
                                    palette: p,
                                    style: widget.columnTitleTextStyle,
                                    onTap: () => widget.onSort(col),
                                  ),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'ACTIONS',
                                  style: widget.columnTitleTextStyle ??
                                      TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.6,
                                        color: p.textMuted,
                                      ),
                                ),
                              ),
                            ],
                            rows: widget.entries.map((entry) {
                              final isSelected =
                                  widget.selectedKeys.contains(entry.key);
                              final isInspected =
                                  widget.inspectedKey == entry.key;

                              return DataRow(
                                selected: isSelected || isInspected,
                                color:
                                    WidgetStateProperty.resolveWith((states) {
                                  if (isInspected) return p.primarySoft;
                                  if (isSelected) return p.selectedRow;
                                  if (states.contains(WidgetState.hovered)) {
                                    return p.hover;
                                  }
                                  return Colors.transparent;
                                }),
                                cells: [
                                  DataCell(
                                    SizedBox(
                                      width: 28,
                                      child: Checkbox(
                                        value: isSelected,
                                        activeColor: p.primary,
                                        checkColor: p.onPrimary,
                                        side: BorderSide(color: p.borderStrong),
                                        onChanged: (_) =>
                                            widget.onToggleSelectKey(entry.key),
                                      ),
                                    ),
                                  ),
                                  DataCell(
                                    KeyPillBadge(
                                      keyLabel: entry.keyLabel,
                                      palette: p,
                                      monospaceFontFamily:
                                          widget.monospaceFontFamily,
                                      highlighted: isInspected,
                                    ),
                                    onTap: () => widget.onInspectEntry(entry),
                                  ),
                                  ...widget.columns.map(
                                    (col) => DataCell(
                                      ValuePreviewBadge(
                                        value: entry.fields[col],
                                        palette: p,
                                        dateFormat: widget.dateFormat,
                                        textStyle: widget.rowTitleTextStyle,
                                        monospaceFontFamily:
                                            widget.monospaceFontFamily,
                                      ),
                                      onTap: () => widget.onInspectEntry(entry),
                                    ),
                                  ),
                                  DataCell(
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        _RowActionIcon(
                                          tooltip: 'Inspect record',
                                          icon: Icons.visibility_outlined,
                                          color: isInspected
                                              ? p.primary
                                              : p.textSecondary,
                                          onPressed: () =>
                                              widget.onInspectEntry(entry),
                                        ),
                                        _RowActionIcon(
                                          tooltip: 'Copy JSON',
                                          icon: Icons.copy_rounded,
                                          color: p.textSecondary,
                                          onPressed: () =>
                                              widget.onCopyEntry(entry),
                                        ),
                                        if (!widget.readOnly) ...[
                                          _RowActionIcon(
                                            tooltip: 'Edit record',
                                            icon: Icons.edit_outlined,
                                            color: p.textSecondary,
                                            onPressed: () =>
                                                widget.onEditEntry(entry),
                                          ),
                                          _RowActionIcon(
                                            tooltip: 'Delete record',
                                            icon: Icons.delete_outline_rounded,
                                            color: p.danger,
                                            onPressed: () =>
                                                widget.onDeleteEntry(entry),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              );
                            }).toList(growable: false),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        _PaginationFooter(
          pageIndex: widget.pageIndex,
          totalPages: widget.totalPages,
          pageSize: widget.pageSize,
          totalFilteredCount: widget.totalFilteredCount,
          currentPageItemCount: widget.entries.length,
          palette: p,
          monospaceFontFamily: widget.monospaceFontFamily,
          onPageChanged: widget.onPageChanged,
          onPageSizeChanged: widget.onPageSizeChanged,
        ),
      ],
    );
  }
}

class _SortableHeader extends StatelessWidget {
  const _SortableHeader({
    required this.label,
    required this.isSorted,
    required this.ascending,
    required this.palette,
    required this.onTap,
    this.style,
  });

  final String label;
  final bool isSorted;
  final bool ascending;
  final HiveUiPalette palette;
  final VoidCallback onTap;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: style ??
                  TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                    color: isSorted ? palette.primary : palette.textSecondary,
                  ),
            ),
            const SizedBox(width: 4),
            Icon(
              isSorted
                  ? (ascending
                      ? Icons.arrow_upward_rounded
                      : Icons.arrow_downward_rounded)
                  : Icons.unfold_more_rounded,
              size: 14,
              color: isSorted
                  ? palette.primary
                  : palette.textMuted.withValues(alpha: 0.6),
            ),
          ],
        ),
      ),
    );
  }
}

class _RowActionIcon extends StatelessWidget {
  const _RowActionIcon({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: IconButton(
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
        padding: const EdgeInsets.all(6),
        icon: Icon(icon, size: 16, color: color),
        onPressed: onPressed,
      ),
    );
  }
}

class _PaginationFooter extends StatelessWidget {
  const _PaginationFooter({
    required this.pageIndex,
    required this.totalPages,
    required this.pageSize,
    required this.totalFilteredCount,
    required this.currentPageItemCount,
    required this.palette,
    required this.monospaceFontFamily,
    required this.onPageChanged,
    required this.onPageSizeChanged,
  });

  final int pageIndex;
  final int totalPages;
  final int pageSize;
  final int totalFilteredCount;
  final int currentPageItemCount;
  final HiveUiPalette palette;
  final String monospaceFontFamily;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int> onPageSizeChanged;

  @override
  Widget build(BuildContext context) {
    final start = totalFilteredCount == 0 ? 0 : (pageIndex * pageSize) + 1;
    final end = totalFilteredCount == 0
        ? 0
        : (start + currentPageItemCount - 1).clamp(0, totalFilteredCount);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Text(
            'Showing $start–$end of $totalFilteredCount',
            style: TextStyle(
              fontFamily: monospaceFontFamily,
              fontSize: 12,
              color: palette.textMuted,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
          const Spacer(),
          Text(
            'Rows:',
            style: TextStyle(fontSize: 12, color: palette.textMuted),
          ),
          const SizedBox(width: 6),
          DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: pageSize,
              dropdownColor: palette.surface,
              style: TextStyle(
                fontFamily: monospaceFontFamily,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: palette.textPrimary,
              ),
              items: const [15, 25, 50, 100]
                  .map(
                    (n) => DropdownMenuItem<int>(
                      value: n,
                      child: Text('$n'),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) onPageSizeChanged(value);
              },
            ),
          ),
          const SizedBox(width: 12),
          IconButton(
            tooltip: 'Previous page',
            onPressed:
                pageIndex > 0 ? () => onPageChanged(pageIndex - 1) : null,
            icon: Icon(
              Icons.chevron_left_rounded,
              color: pageIndex > 0 ? palette.textPrimary : palette.textMuted,
            ),
          ),
          Text(
            '${pageIndex + 1} / $totalPages',
            style: TextStyle(
              fontFamily: monospaceFontFamily,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: palette.textPrimary,
            ),
          ),
          IconButton(
            tooltip: 'Next page',
            onPressed: pageIndex + 1 < totalPages
                ? () => onPageChanged(pageIndex + 1)
                : null,
            icon: Icon(
              Icons.chevron_right_rounded,
              color: pageIndex + 1 < totalPages
                  ? palette.textPrimary
                  : palette.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
