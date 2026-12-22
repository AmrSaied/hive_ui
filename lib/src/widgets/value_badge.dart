import 'package:flutter/material.dart';

import '../core/hive_entry.dart';
import '../core/hive_ui_theme.dart';

/// Displays a Hive entry key inside a crisp monospace pill badge.
class KeyPillBadge extends StatelessWidget {
  /// Creates a [KeyPillBadge].
  const KeyPillBadge({
    super.key,
    required this.keyLabel,
    required this.palette,
    this.monospaceFontFamily = 'monospace',
    this.highlighted = false,
  });

  /// String representation of the Hive key.
  final String keyLabel;

  /// Active color palette.
  final HiveUiPalette palette;

  /// Monospace font family.
  final String monospaceFontFamily;

  /// Whether the parent row is active or selected.
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 160),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: highlighted ? palette.primarySoft : palette.surfaceElevated,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: highlighted
              ? palette.primary.withValues(alpha: 0.4)
              : palette.border,
        ),
      ),
      child: Text(
        keyLabel,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: monospaceFontFamily,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: highlighted ? palette.primary : palette.textPrimary,
          fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// Renders a single Hive field value with semantic type styling (boolean pill,
/// monospace numbers, nested object/list chips, formatted dates, or null tag).
class ValuePreviewBadge extends StatelessWidget {
  /// Creates a [ValuePreviewBadge].
  const ValuePreviewBadge({
    super.key,
    required this.value,
    required this.palette,
    this.dateFormat,
    this.textStyle,
    this.monospaceFontFamily = 'monospace',
    this.maxWidth = 240,
  });

  /// Value to format and display.
  final dynamic value;

  /// Active color palette.
  final HiveUiPalette palette;

  /// Optional date formatting pattern.
  final String? dateFormat;

  /// Optional text style override for plain string values.
  final TextStyle? textStyle;

  /// Monospace font family for numbers and dates.
  final String monospaceFontFamily;

  /// Maximum width before ellipsis truncation.
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final type = HiveEntrySerializer.detectType(value);
    final preview =
        HiveEntrySerializer.formatPreview(value, dateFormat: dateFormat);
    final colors = palette.badgeColors(type, value: value);

    switch (type) {
      case HiveValueType.boolean:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: colors.bg,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: colors.fg,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                preview,
                style: TextStyle(
                  fontFamily: monospaceFontFamily,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: colors.fg,
                ),
              ),
            ],
          ),
        );

      case HiveValueType.object:
      case HiveValueType.list:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: colors.bg,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                type == HiveValueType.object
                    ? Icons.data_object_rounded
                    : Icons.data_array_rounded,
                size: 13,
                color: colors.fg,
              ),
              const SizedBox(width: 5),
              Text(
                preview,
                style: TextStyle(
                  fontFamily: monospaceFontFamily,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: colors.fg,
                ),
              ),
            ],
          ),
        );

      case HiveValueType.number:
        return ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Text(
            preview,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: (textStyle ??
                    TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: colors.fg,
                    ))
                .copyWith(
              fontFamily: monospaceFontFamily,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        );

      case HiveValueType.dateTime:
        return Container(
          constraints: BoxConstraints(maxWidth: maxWidth),
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: colors.bg,
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(
            preview,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: monospaceFontFamily,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: colors.fg,
            ),
          ),
        );

      case HiveValueType.nullValue:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: colors.bg,
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(
            'null',
            style: TextStyle(
              fontFamily: monospaceFontFamily,
              fontSize: 11.5,
              fontStyle: FontStyle.italic,
              color: colors.fg,
            ),
          ),
        );

      case HiveValueType.string:
        return ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Text(
            preview,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textStyle ??
                TextStyle(
                  fontSize: 13,
                  color: palette.textPrimary,
                  height: 1.35,
                ),
          ),
        );
    }
  }
}

/// Compact semantic type pill used on mobile cards and inspector headers.
class TypeChip extends StatelessWidget {
  /// Creates a [TypeChip].
  const TypeChip({
    super.key,
    required this.type,
    required this.palette,
    this.labelOverride,
  });

  /// Semantic value type.
  final HiveValueType type;

  /// Active color palette.
  final HiveUiPalette palette;

  /// Optional custom label.
  final String? labelOverride;

  String get _defaultLabel {
    switch (type) {
      case HiveValueType.string:
        return 'String';
      case HiveValueType.number:
        return 'Number';
      case HiveValueType.boolean:
        return 'Bool';
      case HiveValueType.dateTime:
        return 'Date';
      case HiveValueType.object:
        return 'Object';
      case HiveValueType.list:
        return 'List';
      case HiveValueType.nullValue:
        return 'Null';
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = palette.badgeColors(type, value: true);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: colors.bg,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        labelOverride ?? _defaultLabel,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: colors.fg,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
