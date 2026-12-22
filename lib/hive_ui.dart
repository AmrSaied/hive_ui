/// Modern, adaptive database inspector UI for Hive and Hive CE in Flutter.
///
/// Use [HiveBoxesView] to browse, search, sort, inspect, edit, add, delete,
/// live-watch, and export entries from `hive`, `hive_flutter`, `hive_ce`, or
/// any custom [HiveUiBox] implementation.
library;

export 'src/core/hive_ui_box.dart'
    show
        CustomHiveUiBox,
        ErrorCallback,
        ExportJsonCallback,
        FieldPressedCallback,
        FromJsonConverter,
        HiveBoxAdapter,
        HiveUiBox,
        HiveUiBoxEvent,
        ToJsonConverter;
export 'src/core/hive_ui_theme.dart' show HiveUiDensity, HiveUiTheme;
export 'src/widgets/hive_boxes_view.dart' show HiveBoxesView;
