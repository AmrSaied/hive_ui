import 'package:flutter/material.dart';

import 'hive_entry.dart';

/// Row spacing density for the desktop data table and mobile cards.
enum HiveUiDensity {
  /// Compact developer-tools density showing maximum rows at once.
  compact,

  /// Comfortable spacing with generous breathing room and touch targets.
  comfortable,
}

/// Visual theme configuration for `HiveBoxesView`.
///
/// By default, `HiveBoxesView` automatically derives a crisp light or dark
/// palette from the ambient `Theme.of(context).brightness`, while letting you
/// override accent colors or typography if desired.
class HiveUiTheme {
  /// Creates a custom [HiveUiTheme].
  const HiveUiTheme({
    this.primaryColor,
    this.appBarColor,
    this.columnTitleTextStyle,
    this.rowTitleTextStyle,
    this.monospaceFontFamily = 'monospace',
    this.initialDensity = HiveUiDensity.comfortable,
  });

  /// Primary accent color for active states, buttons, and highlights.
  final Color? primaryColor;

  /// Optional override for the top toolbar background color.
  final Color? appBarColor;

  /// Optional override for column header text styling.
  final TextStyle? columnTitleTextStyle;

  /// Optional override for table cell / row value text styling.
  final TextStyle? rowTitleTextStyle;

  /// Font family used for keys, numeric metrics, and raw JSON.
  final String monospaceFontFamily;

  /// Default row density when the inspector opens.
  final HiveUiDensity initialDensity;
}

/// Resolved, WCAG-compliant color tokens for light and dark inspector surfaces.
class HiveUiPalette {
  /// Creates a resolved color palette.
  const HiveUiPalette({
    required this.isDark,
    required this.canvas,
    required this.surface,
    required this.surfaceElevated,
    required this.sidebar,
    required this.border,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.primary,
    required this.primarySoft,
    required this.onPrimary,
    required this.danger,
    required this.dangerSoft,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.hover,
    required this.selectedRow,
    required this.toolbarBg,
    required this.toolbarForeground,
    required this.codeBg,
  });

  /// Resolves a high-contrast light or dark palette for the active theme.
  factory HiveUiPalette.resolve({
    required Brightness brightness,
    Color? primaryOverride,
    Color? appBarOverride,
  }) {
    final dark = brightness == Brightness.dark;
    final primary = primaryOverride ??
        (dark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB));
    final onPrimary =
        ThemeData.estimateBrightnessForColor(primary) == Brightness.dark
            ? Colors.white
            : const Color(0xFF0F172A);

    if (dark) {
      final toolbarBg = appBarOverride ?? const Color(0xFF0F172A);
      final toolbarFg =
          ThemeData.estimateBrightnessForColor(toolbarBg) == Brightness.dark
              ? const Color(0xFFF8FAFC)
              : const Color(0xFF0F172A);
      return HiveUiPalette(
        isDark: true,
        canvas: const Color(0xFF0B1120),
        surface: const Color(0xFF111827),
        surfaceElevated: const Color(0xFF1E293B),
        sidebar: const Color(0xFF0F172A),
        border: const Color(0xFF1F2937),
        borderStrong: const Color(0xFF334155),
        textPrimary: const Color(0xFFF8FAFC),
        textSecondary: const Color(0xFFCBD5E1),
        textMuted: const Color(0xFF94A3B8),
        primary: primary,
        primarySoft: primary.withValues(alpha: 0.16),
        onPrimary: onPrimary,
        danger: const Color(0xFFF87171),
        dangerSoft: const Color(0xFF7F1D1D).withValues(alpha: 0.45),
        success: const Color(0xFF34D399),
        successSoft: const Color(0xFF064E3B).withValues(alpha: 0.50),
        warning: const Color(0xFFFBBF24),
        warningSoft: const Color(0xFF78350F).withValues(alpha: 0.45),
        hover: const Color(0xFF1E293B).withValues(alpha: 0.65),
        selectedRow: primary.withValues(alpha: 0.14),
        toolbarBg: toolbarBg,
        toolbarForeground: toolbarFg,
        codeBg: const Color(0xFF090E1A),
      );
    }

    final toolbarBg = appBarOverride ?? const Color(0xFFFFFFFF);
    final toolbarFg =
        ThemeData.estimateBrightnessForColor(toolbarBg) == Brightness.dark
            ? Colors.white
            : const Color(0xFF0F172A);
    return HiveUiPalette(
      isDark: false,
      canvas: const Color(0xFFF8FAFC),
      surface: const Color(0xFFFFFFFF),
      surfaceElevated: const Color(0xFFF1F5F9),
      sidebar: const Color(0xFFF1F5F9),
      border: const Color(0xFFE2E8F0),
      borderStrong: const Color(0xFFCBD5E1),
      textPrimary: const Color(0xFF0F172A),
      textSecondary: const Color(0xFF475569),
      textMuted: const Color(0xFF64748B),
      primary: primary,
      primarySoft: primary.withValues(alpha: 0.10),
      onPrimary: onPrimary,
      danger: const Color(0xFFDC2626),
      dangerSoft: const Color(0xFFFEE2E2),
      success: const Color(0xFF059669),
      successSoft: const Color(0xFFD1FAE5),
      warning: const Color(0xFFD97706),
      warningSoft: const Color(0xFFFEF3C7),
      hover: const Color(0xFFF1F5F9),
      selectedRow: primary.withValues(alpha: 0.08),
      toolbarBg: toolbarBg,
      toolbarForeground: toolbarFg,
      codeBg: const Color(0xFFF8FAFC),
    );
  }

  /// Whether this palette targets dark surfaces.
  final bool isDark;

  /// Root scaffold backdrop.
  final Color canvas;

  /// Primary card and table container fill.
  final Color surface;

  /// Subtle elevated input / header / pill fill.
  final Color surfaceElevated;

  /// Left box-navigator sidebar fill.
  final Color sidebar;

  /// Subtle hairline divider border.
  final Color border;

  /// Stronger focus/outline border.
  final Color borderStrong;

  /// Primary high-contrast foreground text (>= 7:1 contrast).
  final Color textPrimary;

  /// Secondary readable text (>= 4.5:1 contrast).
  final Color textSecondary;

  /// Muted caption / metadata text.
  final Color textMuted;

  /// Primary interactive accent color.
  final Color primary;

  /// Subtle tinted background for active accent chips and selection.
  final Color primarySoft;

  /// High-contrast foreground rendered on top of [primary].
  final Color onPrimary;

  /// Destructive action color.
  final Color danger;

  /// Tinted surface for destructive badges/buttons.
  final Color dangerSoft;

  /// Positive / live / true boolean color.
  final Color success;

  /// Tinted surface for positive badges.
  final Color successSoft;

  /// Warning / list / caution color.
  final Color warning;

  /// Tinted surface for warning badges.
  final Color warningSoft;

  /// Row / tile hover highlight.
  final Color hover;

  /// Selected row fill.
  final Color selectedRow;

  /// Top toolbar background color.
  final Color toolbarBg;

  /// Top toolbar text & icon color.
  final Color toolbarForeground;

  /// Code / JSON preview surface fill.
  final Color codeBg;

  /// Returns foreground and soft background colors for a semantic value type.
  ({Color fg, Color bg}) badgeColors(HiveValueType type, {dynamic value}) {
    switch (type) {
      case HiveValueType.boolean:
        final isTrue = value == true;
        return isTrue
            ? (fg: success, bg: successSoft)
            : (fg: danger, bg: dangerSoft);
      case HiveValueType.number:
        return isDark
            ? (
                fg: const Color(0xFF818CF8),
                bg: const Color(0xFF312E81).withValues(alpha: 0.45),
              )
            : (
                fg: const Color(0xFF4338CA),
                bg: const Color(0xFFE0E7FF),
              );
      case HiveValueType.object:
        return isDark
            ? (
                fg: const Color(0xFFC084FC),
                bg: const Color(0xFF581C87).withValues(alpha: 0.45),
              )
            : (
                fg: const Color(0xFF7C3AED),
                bg: const Color(0xFFF3E8FF),
              );
      case HiveValueType.list:
        return (fg: warning, bg: warningSoft);
      case HiveValueType.dateTime:
        return isDark
            ? (
                fg: const Color(0xFF2DD4BF),
                bg: const Color(0xFF134E4A).withValues(alpha: 0.45),
              )
            : (
                fg: const Color(0xFF0F766E),
                bg: const Color(0xFFCCFBF1),
              );
      case HiveValueType.nullValue:
        return (fg: textMuted, bg: surfaceElevated);
      case HiveValueType.string:
        return (fg: textSecondary, bg: surfaceElevated);
    }
  }
}
