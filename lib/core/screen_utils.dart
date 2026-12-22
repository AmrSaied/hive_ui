import 'dart:io';

class ScreenUtils {
  ScreenUtils._();
  static ScreenUtils get instance => ScreenUtils._();

  bool get isDesktopScreen =>
      Platform.isMacOS || Platform.isLinux || Platform.isWindows;

  bool get isMobileScreen => Platform.isIOS || Platform.isAndroid;
}
