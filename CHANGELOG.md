## 2.0.0

### Major UI/UX Overhaul & Modernization
* Complete adaptive redesign built for desktop (`>= 840px` sidebar navigator, sortable data table, slide-over JSON tree inspector drawer) and mobile (`< 840px` box pills, scannable record cards, modal bottom-sheet inspector) with zero horizontal overflow.
* Full Light and Dark theme support with automatic `ThemeData` detection, an in-viewer theme switcher, and `HiveUiTheme` customization.
* First-class **Hive CE (`hive_ce`)** and custom storage support via `HiveUiBox.fromBox(...)` and `HiveUiBox.custom(...)` (fixes GitHub Issue #2) while keeping existing `hiveBoxes` v1.x call sites source-compatible.
* Real-time **Live Watch** (`box.watch()`) auto-refresh toggle plus manual refresh.
* Universal value normalization supporting typed models (`toJson`/`fromJson`), nested `Map`s and `List`s, primitives, `DateTime`, `Enum`, `null`, and graceful fallback for models without `toJson()`.
* Expandable **Fields Tree** & **Raw JSON** inspector views, one-tap copy (field, row, selection, or full box export via `onExportJson`), and double-confirmed Clear Box dialog.
* Type-aware **Add / Edit** dialog supporting Form and JSON modes, custom or auto-generated keys (no longer requires an `id` field), date picker, boolean switches, and inline validation.

### Fixes & Breaking SDK Floor
* Removed all `dart:io` and `dart:html` transitive imports (zero external runtime dependencies) — achieves full **6-platform + WebAssembly (WASM)** compatibility (Android, iOS, Linux, macOS, Web, Windows) and eliminates `hive` vs `hive_ce` dependency conflicts.
* Fixed multi-row deletion index-shifting bug by deleting entries by exact Hive keys instead of positional indices.
* Fixed empty boxes blocking navigation and added graceful closed-box error recovery.
* Fixed leaked controllers, debug `print` statements, and all Flutter 3.x deprecations (`WillPopScope`, `MaterialStateProperty`, `RawKeyEvent`, `RadioListTile.groupValue`).
* Updated SDK constraints to Dart `>=3.5.0 <4.0.0` and Flutter `>=3.24.0`.

## 1.0.14

* Add refresh button.
* Adaptive UI for mobile.

## 1.0.9

* Reduce package dependencies.

## 1.0.8

* Add code documentation.

## 1.0.7

* Write code documentation.

## 1.0.6

* Format files.

## 1.0.5

* Pass static analysis.

## 1.0.4

* Update package description.

## 1.0.3

* Update edit and add row dialogs.

## 1.0.2

* Update links for issue tracker and contributing guidelines.

## 1.0.1

* Add size for table.

## 0.0.1

* Initial release.
