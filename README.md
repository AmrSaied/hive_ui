# Hive UI

A modern, adaptive Flutter database inspector for **Hive** and **Hive CE** — built with developer-tools precision across **Android, iOS, Web, macOS, Windows, and Linux**.

Browse boxes, search across keys and nested values, sort columns, inspect nested JSON trees, edit typed fields, watch live box mutations in real time, and export JSON — all in adaptive Light & Dark themes with zero extra bloat.

## Screenshots

### Desktop Studio (Dark & Light)

| Dark Mode | Light Mode |
| :---: | :---: |
| ![Desktop Dark](https://raw.githubusercontent.com/AmrSaied/hive_ui/main/doc/screenshots/desktop_dark.png) | ![Desktop Light](https://raw.githubusercontent.com/AmrSaied/hive_ui/main/doc/screenshots/desktop_light.png) |

### Mobile Inspector (Dark & Light)

| Dark Mode | Light Mode |
| :---: | :---: |
| ![Mobile Dark](https://raw.githubusercontent.com/AmrSaied/hive_ui/main/doc/screenshots/mobile_dark.png) | ![Mobile Light](https://raw.githubusercontent.com/AmrSaied/hive_ui/main/doc/screenshots/mobile_light.png) |

## Features

- **First-class `hive` & `hive_ce` support**: Works seamlessly with `package:hive`, `package:hive_flutter`, `package:hive_ce`, `package:hive_ce_flutter`, or any custom store via `HiveUiBox.fromBox(...)` and `HiveUiBox.custom(...)`.
- **Adaptive Desktop & Mobile UI**:
  - **Desktop / Tablet (`>= 840px`)**: Left sidebar navigator with box search & record counters, sortable data table with compact/comfortable density toggle, column visibility selector, pagination, and a right-hand slide-over record inspector.
  - **Phone (`< 840px`)**: One-tap box pills, scannable record cards with key & type badges, zero horizontal overflow, and a scrollable bottom-sheet record inspector.
- **Adaptive Light & Dark Themes**: Automatically follows your app's `ThemeData` brightness, plus an instant in-viewer Light/Dark theme toggle and customizable `HiveUiTheme`.
- **Smart Type-Aware Viewer & Editor**:
  - Works with typed models (`toJson`/`fromJson`), raw `Map`s, `List`s, `String`, `int`, `double`, `bool`, `DateTime`, `Enum`, and `null` — even models without `toJson()` fall back safely instead of crashing.
  - Expandable **Fields Tree** + **Raw JSON** tabs in the inspector.
  - Safe typed **Add / Edit** dialog with Form & JSON modes, date picker, boolean switches, number/JSON validation, and optional custom or auto-generated keys.
- **Live Watch & Manual Refresh**: Subscribes to `box.watch()` streams with a live status indicator pill (toggleable anytime) plus manual refresh.
- **One-Tap Copy & JSON Export**: Copy individual fields, full records, selected rows, or export an entire box as formatted JSON via clipboard or `onExportJson`.
- **All 6 Flutter Platforms + WebAssembly (WASM)**: Pure Flutter/Dart implementation with zero external runtime dependencies and zero `dart:io`/`dart:html` imports — full Android, iOS, Web (JS & WASM), macOS, Windows, and Linux support.

## Installation

Add `hive_ui` to your `pubspec.yaml`:

```yaml
dependencies:
  hive_ui: ^2.0.0
```

## Quick Start

### 1. Standard `hive` / `hive_flutter`

```dart
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:hive_ui/hive_ui.dart';

void openInspector(BuildContext context) {
  Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => HiveBoxesView(
        hiveBoxes: {
          Hive.box<Customer>('customers'): Customer.fromJson,
          Hive.box<dynamic>('settings'): (json) => json,
        },
        onError: (message) => debugPrint(message),
      ),
    ),
  );
}
```

### 2. Using with `hive_ce` / `hive_ce_flutter`

`hive_ui` has **zero dependency conflict** with `hive_ce` — you can pass `hive_ce` boxes directly in `hiveBoxes` OR wrap them with `HiveUiBox.fromBox(...)`:

```dart
import 'package:flutter/material.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:hive_ui/hive_ui.dart';

void openHiveCeInspector(BuildContext context) {
  Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => HiveBoxesView(
        title: 'Hive CE Inspector',
        boxes: [
          HiveUiBox.fromBox(
            Hive.box<Customer>('customers'),
            fromJson: Customer.fromJson,
          ),
          HiveUiBox.fromBox(
            Hive.box<dynamic>('app_settings'),
          ),
        ],
      ),
    ),
  );
}
```

If you prefer strict compile-time typing without dynamic dispatch, use `HiveUiBox.custom(...)` or `CustomHiveUiBox(...)`:

```dart
final ceBox = Hive.box<Customer>('customers');

final adapter = HiveUiBox.custom(
  name: ceBox.name,
  isOpen: () => ceBox.isOpen,
  length: () => ceBox.length,
  keys: () => ceBox.keys,
  get: ceBox.get,
  put: (key, value) => ceBox.put(key, value as Customer),
  add: (value) => ceBox.add(value as Customer),
  delete: ceBox.delete,
  clear: ceBox.clear,
  watch: () => ceBox.watch().map(
        (e) => HiveUiBoxEvent(key: e.key, value: e.value, deleted: e.deleted),
      ),
  fromJson: Customer.fromJson,
);
```

## Customization (`HiveBoxesView` Parameters)

| Parameter | Type | Description |
| --- | --- | --- |
| `hiveBoxes` | `Map<Box, FromJsonConverter>` | Standard `package:hive` boxes mapped to `fromJson` converters (v1.x compatible). |
| `boxes` | `List<HiveUiBox>` | Storage-agnostic box adapters (`HiveUiBox.fromBox`, `HiveBoxAdapter`, or `CustomHiveUiBox`). |
| `onError` | `ErrorCallback?` | Optional callback invoked on non-fatal read/write errors (errors also show an in-UI toast). |
| `title` | `String` | Title rendered in the top studio toolbar (defaults to `'Hive Inspector'`). |
| `theme` | `HiveUiTheme?` | Custom primary accent, toolbar color, monospace font family, text styles, and default density. |
| `initialThemeMode` | `ThemeMode?` | Optional initial light/dark override; follows ambient `Theme.of(context)` when `null`. |
| `liveWatch` | `bool` | Enables real-time `box.watch()` auto-refresh on open (defaults to `true`). |
| `readOnly` | `bool` | Hides add, edit, delete, and clear controls when `true` (defaults to `false`). |
| `dateFormat` | `String?` | Optional pure-Dart date pattern such as `'yyyy-MM-dd HH:mm'`. |
| `onExportJson` | `ExportJsonCallback?` | Custom handler for box JSON exports; copies to clipboard when omitted. |
| `appBarColor` | `Color?` | Shorthand toolbar background color override (v1.x compatible). |
| `columnTitleTextStyle` | `TextStyle?` | Shorthand table header text style override (v1.x compatible). |
| `rowTitleTextStyle` | `TextStyle?` | Shorthand table cell text style override (v1.x compatible). |

## Migrating from v1.x to v2.0.0

- **Dart & Flutter SDK**: Minimum SDK updated to Dart `>=3.5.0 <4.0.0` and Flutter `>=3.24.0`.
- **Existing `HiveBoxesView` call sites keep working**: `hiveBoxes`, `onError`, `appBarColor`, `columnTitleTextStyle`, `rowTitleTextStyle`, `dateFormat`, and `import 'package:hive_ui/boxes_view.dart';` are all preserved.
- **`onError` is now optional** and empty boxes now open cleanly with an empty-state panel instead of reporting an error.
- **Prefer `import 'package:hive_ui/hive_ui.dart';`** to access `HiveUiBox`, `HiveUiTheme`, and `HiveUiDensity`.

## Example

See the complete runnable sample in the [example](https://github.com/AmrSaied/hive_ui/tree/main/example) directory.

## Issues & Contributing

Found a bug or want to request a feature? Open an issue in the [GitHub issue tracker](https://github.com/AmrSaied/hive_ui/issues) or read the [contributing guidelines](https://github.com/AmrSaied/hive_ui/blob/main/Contributing.md).

## License

MIT License — see [LICENSE](https://github.com/AmrSaied/hive_ui/blob/main/LICENSE).
