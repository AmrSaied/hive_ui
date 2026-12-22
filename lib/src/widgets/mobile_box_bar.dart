import 'package:flutter/material.dart';

import '../core/hive_ui_box.dart';
import '../core/hive_ui_theme.dart';

/// Compact horizontal box selector bar rendered on phone viewports (`< 840px`),
/// with one-tap chip switching and an "All boxes" bottom-sheet picker.
class MobileBoxBar extends StatelessWidget {
  /// Creates a [MobileBoxBar].
  const MobileBoxBar({
    super.key,
    required this.boxes,
    required this.activeBoxName,
    required this.onSelectBox,
    required this.palette,
    required this.monospaceFontFamily,
  });

  /// Registered Hive boxes.
  final List<HiveUiBox> boxes;

  /// Active box name.
  final String? activeBoxName;

  /// Invoked when the user picks a box.
  final ValueChanged<String> onSelectBox;

  /// Active color palette.
  final HiveUiPalette palette;

  /// Monospace font family.
  final String monospaceFontFamily;

  @override
  Widget build(BuildContext context) {
    if (boxes.isEmpty) return const SizedBox.shrink();

    return Container(
      height: 54,
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(bottom: BorderSide(color: palette.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: boxes.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final box = boxes[index];
                final isSelected = box.name == activeBoxName;
                return Semantics(
                  button: true,
                  selected: isSelected,
                  label: 'Select box ${box.name}',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => onSelectBox(box.name),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? palette.primary
                            : palette.surfaceElevated,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: isSelected ? palette.primary : palette.border,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            box.isOpen
                                ? Icons.storage_rounded
                                : Icons.lock_outline_rounded,
                            size: 14,
                            color: isSelected
                                ? palette.onPrimary
                                : (box.isOpen
                                    ? palette.textSecondary
                                    : palette.danger),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            box.name,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? palette.onPrimary
                                  : palette.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? palette.onPrimary.withValues(alpha: 0.2)
                                  : palette.surface,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${box.length}',
                              style: TextStyle(
                                fontFamily: monospaceFontFamily,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? palette.onPrimary
                                    : palette.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (boxes.length > 2) ...[
            VerticalDivider(
                width: 1, indent: 10, endIndent: 10, color: palette.border),
            IconButton(
              tooltip: 'Browse all boxes',
              onPressed: () => _openBoxPickerSheet(context),
              icon: Icon(
                Icons.unfold_more_rounded,
                size: 20,
                color: palette.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _openBoxPickerSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.borderStrong,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Row(
                  children: [
                    Text(
                      'Select Hive Box',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: palette.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${boxes.length} boxes',
                      style:
                          TextStyle(fontSize: 12.5, color: palette.textMuted),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: palette.border),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: boxes.length,
                  itemBuilder: (_, index) {
                    final box = boxes[index];
                    final selected = box.name == activeBoxName;
                    return ListTile(
                      leading: Icon(
                        box.isOpen
                            ? Icons.table_rows_rounded
                            : Icons.lock_outline_rounded,
                        color: selected
                            ? palette.primary
                            : (box.isOpen ? palette.textMuted : palette.danger),
                      ),
                      title: Text(
                        box.name,
                        style: TextStyle(
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color:
                              selected ? palette.primary : palette.textPrimary,
                        ),
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? palette.primarySoft
                              : palette.surfaceElevated,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${box.length}',
                          style: TextStyle(
                            fontFamily: monospaceFontFamily,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selected
                                ? palette.primary
                                : palette.textSecondary,
                          ),
                        ),
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        onSelectBox(box.name);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
