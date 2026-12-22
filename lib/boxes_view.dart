/// Legacy import compatibility for [HiveBoxesView] and callback typedefs.
///
/// Prefer importing `package:hive_ui/hive_ui.dart` in new code.
library;

export 'src/core/hive_ui_box.dart'
    show
        ErrorCallback,
        ExportJsonCallback,
        FieldPressedCallback,
        FromJsonConverter,
        ToJsonConverter;
export 'src/widgets/hive_boxes_view.dart' show HiveBoxesView;
