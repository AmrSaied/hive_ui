import 'package:flutter/material.dart';

import '../core/hive_ui_box.dart';
import '../core/hive_ui_theme.dart';

/// Desktop sidebar navigator displaying all registered Hive boxes, live entry
/// counts, open/closed indicators, and instant box search.
class SidebarNavigator extends StatefulWidget {
  /// Creates a [SidebarNavigator].
  const SidebarNavigator({
    super.key,
    required this.boxes,
    required this.totalBoxes,
    required this.totalRecords,
    required this.activeBoxName,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.onSelectBox,
    required this.palette,
    required this.monospaceFontFamily,
  });

  /// Filtered list of boxes to render.
  final List<HiveUiBox> boxes;

  /// Total count of registered boxes.
  final int totalBoxes;

  /// Total entry count across all open boxes.
  final int totalRecords;

  /// Name of the currently selected box.
  final String? activeBoxName;

  /// Current sidebar search filter text.
  final String searchQuery;

  /// Invoked when the user types in the box filter input.
  final ValueChanged<String> onSearchChanged;

  /// Invoked when the user taps a box item.
  final ValueChanged<String> onSelectBox;

  /// Active color palette.
  final HiveUiPalette palette;

  /// Monospace font family for count pills.
  final String monospaceFontFamily;

  @override
  State<SidebarNavigator> createState() => _SidebarNavigatorState();
}

class _SidebarNavigatorState extends State<SidebarNavigator> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.searchQuery);
  }

  @override
  void didUpdateWidget(covariant SidebarNavigator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.searchQuery != _searchController.text) {
      _searchController.text = widget.searchQuery;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;

    return Container(
      width: 264,
      decoration: BoxDecoration(
        color: p.sidebar,
        border: Border(right: BorderSide(color: p.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Row(
              children: [
                Expanded(
                  child: _StatMiniCard(
                    label: 'BOXES',
                    value: '${widget.totalBoxes}',
                    palette: p,
                    monospaceFontFamily: widget.monospaceFontFamily,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StatMiniCard(
                    label: 'RECORDS',
                    value: '${widget.totalRecords}',
                    palette: p,
                    monospaceFontFamily: widget.monospaceFontFamily,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
            child: SizedBox(
              height: 40,
              child: TextField(
                controller: _searchController,
                onChanged: widget.onSearchChanged,
                style: TextStyle(fontSize: 13, color: p.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Filter boxes...',
                  hintStyle: TextStyle(fontSize: 13, color: p.textMuted),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 18,
                    color: p.textMuted,
                  ),
                  suffixIcon: widget.searchQuery.isNotEmpty
                      ? IconButton(
                          tooltip: 'Clear box filter',
                          icon: Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: p.textMuted,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            widget.onSearchChanged('');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: p.surface,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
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
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
            child: Text(
              'COLLECTIONS',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: p.textMuted,
              ),
            ),
          ),
          Expanded(
            child: widget.boxes.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'No boxes match "${widget.searchQuery}"',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: p.textMuted),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(10, 2, 10, 14),
                    itemCount: widget.boxes.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 3),
                    itemBuilder: (context, index) {
                      final box = widget.boxes[index];
                      final isActive = box.name == widget.activeBoxName;
                      return _SidebarBoxTile(
                        box: box,
                        isActive: isActive,
                        palette: p,
                        monospaceFontFamily: widget.monospaceFontFamily,
                        onTap: () => widget.onSelectBox(box.name),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _StatMiniCard extends StatelessWidget {
  const _StatMiniCard({
    required this.label,
    required this.value,
    required this.palette,
    required this.monospaceFontFamily,
  });

  final String label;
  final String value;
  final HiveUiPalette palette;
  final String monospaceFontFamily;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              color: palette.textMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontFamily: monospaceFontFamily,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: palette.textPrimary,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarBoxTile extends StatefulWidget {
  const _SidebarBoxTile({
    required this.box,
    required this.isActive,
    required this.palette,
    required this.monospaceFontFamily,
    required this.onTap,
  });

  final HiveUiBox box;
  final bool isActive;
  final HiveUiPalette palette;
  final String monospaceFontFamily;
  final VoidCallback onTap;

  @override
  State<_SidebarBoxTile> createState() => _SidebarBoxTileState();
}

class _SidebarBoxTileState extends State<_SidebarBoxTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final bg = widget.isActive
        ? p.primarySoft
        : (_hovered ? p.hover : Colors.transparent);

    return Semantics(
      button: true,
      selected: widget.isActive,
      label: 'Box ${widget.box.name}, ${widget.box.length} records',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(9),
            onTap: widget.onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: widget.isActive
                      ? p.primary.withValues(alpha: 0.35)
                      : Colors.transparent,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 3,
                    height: 20,
                    decoration: BoxDecoration(
                      color: widget.isActive ? p.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    widget.box.isOpen
                        ? Icons.table_rows_rounded
                        : Icons.lock_outline_rounded,
                    size: 16,
                    color: !widget.box.isOpen
                        ? p.danger
                        : (widget.isActive ? p.primary : p.textMuted),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      widget.box.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight:
                            widget.isActive ? FontWeight.w700 : FontWeight.w500,
                        color: widget.isActive ? p.primary : p.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: widget.isActive
                          ? p.primary.withValues(alpha: 0.16)
                          : p.surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: widget.isActive
                            ? p.primary.withValues(alpha: 0.3)
                            : p.border,
                      ),
                    ),
                    child: Text(
                      widget.box.isOpen ? '${widget.box.length}' : 'closed',
                      style: TextStyle(
                        fontFamily: widget.monospaceFontFamily,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: !widget.box.isOpen
                            ? p.danger
                            : (widget.isActive ? p.primary : p.textSecondary),
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
