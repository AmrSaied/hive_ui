import 'package:flutter/material.dart';

import '../core/hive_ui_theme.dart';

/// Polished empty, no-results, or error state panel rendered inside the
/// inspector workspace.
class HiveUiStatePanel extends StatelessWidget {
  /// Creates a [HiveUiStatePanel].
  const HiveUiStatePanel({
    super.key,
    required this.palette,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.isError = false,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
  });

  /// Active color palette.
  final HiveUiPalette palette;

  /// Vector icon displayed inside the emblem container.
  final IconData icon;

  /// Headline describing the state.
  final String title;

  /// Helpful explanation or recovery guidance.
  final String subtitle;

  /// Uses danger accent styling when `true`.
  final bool isError;

  /// Optional primary CTA button label.
  final String? actionLabel;

  /// Optional icon for the primary CTA button.
  final IconData? actionIcon;

  /// Optional callback invoked when the CTA is pressed.
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final accent = isError ? palette.danger : palette.primary;
    final accentBg = isError ? palette.dangerSoft : palette.primarySoft;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: palette.border),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: accentBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, size: 28, color: accent),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.5,
                    color: palette.textSecondary,
                  ),
                ),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: onAction,
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor:
                          isError ? Colors.white : palette.onPrimary,
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: Icon(actionIcon ?? Icons.refresh_rounded, size: 18),
                    label: Text(
                      actionLabel!,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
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
