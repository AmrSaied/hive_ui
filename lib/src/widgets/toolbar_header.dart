import 'package:flutter/material.dart';

import '../core/hive_ui_theme.dart';

/// Top studio toolbar rendered across both desktop and phone layouts.
class ToolbarHeader extends StatelessWidget {
  /// Creates a [ToolbarHeader].
  const ToolbarHeader({
    super.key,
    required this.title,
    required this.activeBoxName,
    required this.isWide,
    required this.liveWatch,
    required this.isDark,
    required this.density,
    required this.readOnly,
    required this.canPop,
    required this.palette,
    required this.onToggleLiveWatch,
    required this.onToggleTheme,
    required this.onToggleDensity,
    required this.onRefresh,
    required this.onAddRecord,
    required this.onExportJson,
    required this.onClearBox,
  });

  /// Main inspector title.
  final String title;

  /// Currently selected box name.
  final String? activeBoxName;

  /// Whether the layout is in desktop/wide mode (`>= 840px`).
  final bool isWide;

  /// Whether live watch stream updates are enabled.
  final bool liveWatch;

  /// Whether dark theme is currently active.
  final bool isDark;

  /// Active table density.
  final HiveUiDensity density;

  /// Whether mutation actions are hidden.
  final bool readOnly;

  /// Whether the current route can be popped.
  final bool canPop;

  /// Active color palette.
  final HiveUiPalette palette;

  /// Toggles live box watching.
  final VoidCallback onToggleLiveWatch;

  /// Toggles light/dark mode inside the inspector.
  final VoidCallback onToggleTheme;

  /// Toggles compact vs comfortable table density.
  final VoidCallback onToggleDensity;

  /// Forces a manual refresh of the active box.
  final VoidCallback onRefresh;

  /// Opens the add-record dialog.
  final VoidCallback? onAddRecord;

  /// Copies/exports active box entries as pretty JSON.
  final VoidCallback? onExportJson;

  /// Triggers double-confirmed clear box dialog.
  final VoidCallback? onClearBox;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final fg = p.toolbarForeground;

    return Container(
      decoration: BoxDecoration(
        color: p.toolbarBg,
        border: Border(bottom: BorderSide(color: p.border)),
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 58,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: isWide ? 16 : 8),
            child: Row(
              children: [
                if (canPop) ...[
                  IconButton(
                    tooltip: 'Back',
                    onPressed: () => Navigator.maybePop(context),
                    icon: Icon(Icons.arrow_back_rounded, color: fg, size: 20),
                  ),
                ],
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        p.primary,
                        p.primary.withValues(alpha: 0.75),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    Icons.hexagon_rounded,
                    size: 18,
                    color: p.onPrimary,
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                            color: fg,
                          ),
                        ),
                      ),
                      if (isWide && activeBoxName != null) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: fg.withValues(alpha: 0.45),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: p.primarySoft,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Text(
                            activeBoxName!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: p.primary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const Spacer(),
                _LiveWatchPill(
                  liveWatch: liveWatch,
                  compact: !isWide,
                  palette: p,
                  onTap: onToggleLiveWatch,
                ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Refresh box',
                  onPressed: onRefresh,
                  icon: Icon(Icons.refresh_rounded, size: 20, color: fg),
                ),
                if (isWide) ...[
                  IconButton(
                    tooltip: density == HiveUiDensity.compact
                        ? 'Switch to comfortable density'
                        : 'Switch to compact density',
                    onPressed: onToggleDensity,
                    icon: Icon(
                      density == HiveUiDensity.compact
                          ? Icons.view_agenda_outlined
                          : Icons.table_rows_outlined,
                      size: 20,
                      color: fg,
                    ),
                  ),
                  IconButton(
                    tooltip: isDark
                        ? 'Switch to light theme'
                        : 'Switch to dark theme',
                    onPressed: onToggleTheme,
                    icon: Icon(
                      isDark
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                      size: 20,
                      color: fg,
                    ),
                  ),
                  if (onExportJson != null) ...[
                    const SizedBox(width: 4),
                    OutlinedButton.icon(
                      onPressed: onExportJson,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: fg,
                        side: BorderSide(color: p.borderStrong),
                        minimumSize: const Size(0, 38),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(9),
                        ),
                      ),
                      icon: const Icon(Icons.code_rounded, size: 16),
                      label: const Text(
                        'Export JSON',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  if (!readOnly && onAddRecord != null) ...[
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: onAddRecord,
                      style: FilledButton.styleFrom(
                        backgroundColor: p.primary,
                        foregroundColor: p.onPrimary,
                        minimumSize: const Size(0, 38),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(9),
                        ),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text(
                        'Add Record',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ] else ...[
                  if (!readOnly && onAddRecord != null)
                    IconButton(
                      tooltip: 'Add record',
                      onPressed: onAddRecord,
                      icon: Icon(Icons.add_circle_rounded,
                          size: 23, color: p.primary),
                    ),
                  PopupMenuButton<String>(
                    tooltip: 'More options',
                    color: p.surface,
                    icon: Icon(Icons.more_vert_rounded, size: 20, color: fg),
                    onSelected: (value) {
                      switch (value) {
                        case 'theme':
                          onToggleTheme();
                        case 'export':
                          onExportJson?.call();
                        case 'clear':
                          onClearBox?.call();
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem<String>(
                        value: 'theme',
                        child: Row(
                          children: [
                            Icon(
                              isDark
                                  ? Icons.light_mode_outlined
                                  : Icons.dark_mode_outlined,
                              size: 18,
                              color: p.textPrimary,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              isDark ? 'Light Theme' : 'Dark Theme',
                              style: TextStyle(color: p.textPrimary),
                            ),
                          ],
                        ),
                      ),
                      if (onExportJson != null)
                        PopupMenuItem<String>(
                          value: 'export',
                          child: Row(
                            children: [
                              Icon(Icons.code_rounded,
                                  size: 18, color: p.textPrimary),
                              const SizedBox(width: 10),
                              Text(
                                'Export Box JSON',
                                style: TextStyle(color: p.textPrimary),
                              ),
                            ],
                          ),
                        ),
                      if (!readOnly && onClearBox != null)
                        PopupMenuItem<String>(
                          value: 'clear',
                          child: Row(
                            children: [
                              Icon(Icons.delete_sweep_outlined,
                                  size: 18, color: p.danger),
                              const SizedBox(width: 10),
                              Text(
                                'Clear Box',
                                style: TextStyle(color: p.danger),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LiveWatchPill extends StatelessWidget {
  const _LiveWatchPill({
    required this.liveWatch,
    required this.compact,
    required this.palette,
    required this.onTap,
  });

  final bool liveWatch;
  final bool compact;
  final HiveUiPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = liveWatch ? palette.success : palette.textMuted;
    final bg = liveWatch ? palette.successSoft : palette.surfaceElevated;

    return Tooltip(
      message: liveWatch
          ? 'Live auto-refresh active (tap to pause)'
          : 'Live auto-refresh paused (tap to resume)',
      child: Semantics(
        button: true,
        label: liveWatch ? 'Live updates on' : 'Live updates paused',
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onTap,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 8 : 10,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: liveWatch
                      ? palette.success.withValues(alpha: 0.35)
                      : palette.border,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: fg,
                      shape: BoxShape.circle,
                    ),
                  ),
                  if (!compact) ...[
                    const SizedBox(width: 6),
                    Text(
                      liveWatch ? 'Live' : 'Paused',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
