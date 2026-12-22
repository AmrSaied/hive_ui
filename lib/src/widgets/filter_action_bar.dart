import 'package:flutter/material.dart';

import '../core/hive_ui_theme.dart';

/// Sticky search, sort, column filter, and contextual bulk-action toolbar.
class FilterActionBar extends StatefulWidget {
  /// Creates a [FilterActionBar].
  const FilterActionBar({
    super.key,
    required this.isWide,
    required this.searchQuery,
    required this.searchColumn,
    required this.sortColumn,
    required this.sortAscending,
    required this.allColumns,
    required this.visibleColumnsCount,
    required this.totalCount,
    required this.filteredCount,
    required this.selectedCount,
    required this.readOnly,
    required this.palette,
    required this.monospaceFontFamily,
    required this.onSearchChanged,
    required this.onSearchColumnChanged,
    required this.onSortSelected,
    required this.onOpenColumnsDialog,
    required this.onCopySelected,
    required this.onDeleteSelected,
    required this.onClearSelection,
    required this.onClearBox,
  });

  /// Desktop (`true`) vs phone (`false`) layout mode.
  final bool isWide;

  /// Active entry search query.
  final String searchQuery;

  /// Active search scope (`null` = all fields, `'__key__'` = key, or column name).
  final String? searchColumn;

  /// Active sort column.
  final String? sortColumn;

  /// Whether sort direction is ascending.
  final bool sortAscending;

  /// All discovered columns in the box.
  final List<String> allColumns;

  /// Number of currently visible columns.
  final int visibleColumnsCount;

  /// Total entries in the box.
  final int totalCount;

  /// Entries matching the active search.
  final int filteredCount;

  /// Number of rows selected via checkboxes.
  final int selectedCount;

  /// Whether destructive actions are disabled.
  final bool readOnly;

  /// Active color palette.
  final HiveUiPalette palette;

  /// Monospace font family.
  final String monospaceFontFamily;

  /// Called when search text changes.
  final ValueChanged<String> onSearchChanged;

  /// Called when search column scope changes.
  final ValueChanged<String?> onSearchColumnChanged;

  /// Called when user picks a sort column.
  final ValueChanged<String?> onSortSelected;

  /// Called when user taps the Columns button.
  final VoidCallback onOpenColumnsDialog;

  /// Copies selected rows as pretty JSON.
  final VoidCallback onCopySelected;

  /// Deletes selected rows with confirmation.
  final VoidCallback onDeleteSelected;

  /// Clears multi-selection.
  final VoidCallback onClearSelection;

  /// Clears all entries in the active box.
  final VoidCallback onClearBox;

  @override
  State<FilterActionBar> createState() => _FilterActionBarState();
}

class _FilterActionBarState extends State<FilterActionBar> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.searchQuery);
  }

  @override
  void didUpdateWidget(covariant FilterActionBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.searchQuery != _controller.text) {
      _controller.text = widget.searchQuery;
      _controller.selection = TextSelection.collapsed(
        offset: _controller.text.length,
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final hasSelection = widget.selectedCount > 0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final useSingleRow = widget.isWide && constraints.maxWidth >= 760;
        return Container(
          padding: EdgeInsets.fromLTRB(
            widget.isWide ? 16 : 12,
            10,
            widget.isWide ? 16 : 12,
            10,
          ),
          decoration: BoxDecoration(
            color: p.surface,
            border: Border(bottom: BorderSide(color: p.border)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (useSingleRow)
                _buildWideControls(p)
              else
                _buildPhoneControls(p),
              if (hasSelection) ...[
                const SizedBox(height: 10),
                _buildSelectionBanner(p),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildWideControls(HiveUiPalette p) {
    final isFiltered = widget.searchQuery.trim().isNotEmpty;

    return Row(
      children: [
        Expanded(
          flex: 3,
          child: _buildSearchField(p),
        ),
        const SizedBox(width: 8),
        _buildScopeMenu(p),
        const SizedBox(width: 8),
        _buildSortMenu(p),
        if (widget.allColumns.isNotEmpty) ...[
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: widget.onOpenColumnsDialog,
            style: OutlinedButton.styleFrom(
              foregroundColor: p.textPrimary,
              side: BorderSide(color: p.border),
              backgroundColor: p.surfaceElevated,
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9),
              ),
            ),
            icon: Icon(Icons.view_column_rounded,
                size: 16, color: p.textSecondary),
            label: Text(
              'Columns (${widget.visibleColumnsCount}/${widget.allColumns.length})',
              style:
                  const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
        ],
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: isFiltered ? p.primarySoft : p.surfaceElevated,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            isFiltered
                ? '${widget.filteredCount} of ${widget.totalCount}'
                : '${widget.totalCount} ${widget.totalCount == 1 ? 'record' : 'records'}',
            style: TextStyle(
              fontFamily: widget.monospaceFontFamily,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isFiltered ? p.primary : p.textSecondary,
            ),
          ),
        ),
        if (!widget.readOnly && widget.totalCount > 0) ...[
          const SizedBox(width: 8),
          Tooltip(
            message: 'Clear all entries in box',
            child: IconButton(
              onPressed: widget.onClearBox,
              style: IconButton.styleFrom(
                foregroundColor: p.danger,
                backgroundColor: p.dangerSoft.withValues(alpha: 0.65),
                minimumSize: const Size(40, 40),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              icon: const Icon(Icons.delete_sweep_outlined, size: 19),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPhoneControls(HiveUiPalette p) {
    final isFiltered = widget.searchQuery.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSearchField(p),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _buildSortMenu(p),
                _buildScopeMenu(p),
                if (widget.isWide && widget.allColumns.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: widget.onOpenColumnsDialog,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: p.textPrimary,
                      side: BorderSide(color: p.border),
                      backgroundColor: p.surfaceElevated,
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(9),
                      ),
                    ),
                    icon: Icon(
                      Icons.view_column_rounded,
                      size: 16,
                      color: p.textSecondary,
                    ),
                    label: Text(
                      '${widget.visibleColumnsCount}/${widget.allColumns.length}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isFiltered
                      ? '${widget.filteredCount}/${widget.totalCount}'
                      : '${widget.totalCount} ${widget.totalCount == 1 ? 'entry' : 'entries'}',
                  style: TextStyle(
                    fontFamily: widget.monospaceFontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isFiltered ? p.primary : p.textMuted,
                  ),
                ),
                if (widget.isWide &&
                    !widget.readOnly &&
                    widget.totalCount > 0) ...[
                  const SizedBox(width: 8),
                  Tooltip(
                    message: 'Clear all entries in box',
                    child: IconButton(
                      onPressed: widget.onClearBox,
                      style: IconButton.styleFrom(
                        foregroundColor: p.danger,
                        backgroundColor: p.dangerSoft.withValues(alpha: 0.65),
                        minimumSize: const Size(38, 38),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(9),
                        ),
                      ),
                      icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSearchField(HiveUiPalette p) {
    final scopeLabel = widget.searchColumn == null
        ? 'keys, fields, and values'
        : widget.searchColumn == '__key__'
            ? 'keys'
            : '"${widget.searchColumn}"';

    return SizedBox(
      height: 40,
      child: TextField(
        controller: _controller,
        onChanged: widget.onSearchChanged,
        style: TextStyle(fontSize: 13.5, color: p.textPrimary),
        decoration: InputDecoration(
          hintText: 'Search $scopeLabel...',
          hintStyle: TextStyle(fontSize: 13.5, color: p.textMuted),
          prefixIcon: Icon(Icons.search_rounded, size: 18, color: p.textMuted),
          suffixIcon: widget.searchQuery.isNotEmpty
              ? IconButton(
                  tooltip: 'Clear search',
                  icon: Icon(Icons.close_rounded, size: 16, color: p.textMuted),
                  onPressed: () {
                    _controller.clear();
                    widget.onSearchChanged('');
                  },
                )
              : null,
          filled: true,
          fillColor: p.surfaceElevated,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(9),
            borderSide: BorderSide(color: p.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(9),
            borderSide: BorderSide(color: p.primary, width: 1.5),
          ),
        ),
      ),
    );
  }

  Widget _buildScopeMenu(HiveUiPalette p) {
    final label = widget.searchColumn == null
        ? 'All fields'
        : widget.searchColumn == '__key__'
            ? 'Key'
            : widget.searchColumn!;

    return PopupMenuButton<String>(
      tooltip: 'Filter search scope',
      color: p.surface,
      onSelected: (value) {
        widget.onSearchColumnChanged(value == '__all__' ? null : value);
      },
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          value: '__all__',
          child: Text('All fields', style: TextStyle(color: p.textPrimary)),
        ),
        PopupMenuItem<String>(
          value: '__key__',
          child: Text('Key only', style: TextStyle(color: p.textPrimary)),
        ),
        ...widget.allColumns.map(
          (col) => PopupMenuItem<String>(
            value: col,
            child: Text(col, style: TextStyle(color: p.textPrimary)),
          ),
        ),
      ],
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color:
              widget.searchColumn != null ? p.primarySoft : p.surfaceElevated,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: widget.searchColumn != null
                ? p.primary.withValues(alpha: 0.4)
                : p.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.filter_list_rounded,
              size: 16,
              color: widget.searchColumn != null ? p.primary : p.textSecondary,
            ),
            const SizedBox(width: 5),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 96),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color:
                      widget.searchColumn != null ? p.primary : p.textPrimary,
                ),
              ),
            ),
            Icon(
              Icons.arrow_drop_down_rounded,
              size: 18,
              color: p.textMuted,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSortMenu(HiveUiPalette p) {
    final hasSort = widget.sortColumn != null;
    final label = !hasSort
        ? 'Sort'
        : widget.sortColumn == '__key__'
            ? 'Key'
            : widget.sortColumn!;

    return PopupMenuButton<String>(
      tooltip: 'Sort entries',
      color: p.surface,
      onSelected: (value) {
        widget.onSortSelected(value == '__none__' ? null : value);
      },
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          value: '__none__',
          child: Text('Default order', style: TextStyle(color: p.textPrimary)),
        ),
        PopupMenuItem<String>(
          value: '__key__',
          child: Text('Sort by Key', style: TextStyle(color: p.textPrimary)),
        ),
        ...widget.allColumns.map(
          (col) => PopupMenuItem<String>(
            value: col,
            child: Text('Sort by $col', style: TextStyle(color: p.textPrimary)),
          ),
        ),
      ],
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: hasSort ? p.primarySoft : p.surfaceElevated,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: hasSort ? p.primary.withValues(alpha: 0.4) : p.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              !hasSort
                  ? Icons.swap_vert_rounded
                  : (widget.sortAscending
                      ? Icons.arrow_upward_rounded
                      : Icons.arrow_downward_rounded),
              size: 16,
              color: hasSort ? p.primary : p.textSecondary,
            ),
            const SizedBox(width: 5),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 96),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: hasSort ? p.primary : p.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectionBanner(HiveUiPalette p) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: p.primarySoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.primary.withValues(alpha: 0.35)),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_circle_rounded, size: 17, color: p.primary),
              const SizedBox(width: 8),
              Text(
                '${widget.selectedCount} selected',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: p.primary,
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              OutlinedButton.icon(
                onPressed: widget.onCopySelected,
                style: OutlinedButton.styleFrom(
                  foregroundColor: p.primary,
                  side: BorderSide(color: p.primary.withValues(alpha: 0.45)),
                  minimumSize: const Size(0, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                icon: const Icon(Icons.copy_rounded, size: 15),
                label:
                    const Text('Copy JSON', style: TextStyle(fontSize: 12.5)),
              ),
              if (!widget.readOnly)
                FilledButton.icon(
                  onPressed: widget.onDeleteSelected,
                  style: FilledButton.styleFrom(
                    backgroundColor: p.danger,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 15),
                  label: const Text('Delete', style: TextStyle(fontSize: 12.5)),
                ),
              TextButton(
                onPressed: widget.onClearSelection,
                style: TextButton.styleFrom(
                  foregroundColor: p.textSecondary,
                  minimumSize: const Size(0, 34),
                ),
                child: const Text('Clear', style: TextStyle(fontSize: 12.5)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
