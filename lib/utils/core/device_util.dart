import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/utils/theme/theme.dart';
import 'package:package_info_plus/package_info_plus.dart';

late PackageInfo packageInfo;
late AndroidDeviceInfo androidDeviceInfo;
late WindowsDeviceInfo windowsDeviceInfo;
late LinuxDeviceInfo linuxDeviceInfo;

class DeviceUtil {
  static double getHeight(BuildContext context) {
    return MediaQuery.of(context).size.height;
  }

  static double getWidth(BuildContext context) {
    return MediaQuery.of(context).size.width;
  }

  /// Shortest side of a tablet (Android's sw600dp).
  static const double tabletSide = 600;

  /// Room for two columns, nav rail left out.
  static const double twoPaneWidth = 840;

  /// Fingers, not a mouse: phone, tablet, debug preview frame.
  static bool get isTouch => isMobile || ThemeUtils.mobilePreviewWidth != null;

  /// Touch UI at any width; a narrow desktop window gets it too.
  static bool isMobileLayout(BuildContext context) =>
      isTouch || MediaQuery.widthOf(context) < context.theme.breakpoints.lg;

  /// Tablet: the mobile UI with the nav rail on the left. Reads the whole
  /// screen, so ask above the rail ([MediaQuery] below it is the page's).
  static bool isTabletLayout(BuildContext context) =>
      isTouch && MediaQuery.sizeOf(context).shortestSide >= tabletSide;

  /// Mobile page wide enough for two columns.
  static bool isTwoPane(BuildContext context) =>
      isTwoPaneSize(MediaQuery.sizeOf(context));

  static bool isTwoPaneSize(Size size) =>
      isTouch && size.width >= twoPaneWidth && size.height >= tabletSide;

  /// Orientations outside full screen: a tablet turns freely, a phone stays
  /// upright.
  static List<DeviceOrientation> get restOrientations {
    final view = WidgetsBinding.instance.platformDispatcher.views.firstOrNull;
    final tablet =
        view != null &&
        (view.physicalSize / view.devicePixelRatio).shortestSide >= tabletSide;
    return tablet ? DeviceOrientation.values : [DeviceOrientation.portraitUp];
  }

  static T device<T>({
    required BuildContext context,
    required T mobile,
    required T desktop,
  }) {
    return isMobileLayout(context) ? mobile : desktop;
  }

  static Y deviceWidgetFunction<T, Y>({
    required Y Function(T buildchild) mobile,
    required Y Function(T buildchild) desktop,
    required T child,
    required BuildContext context,
  }) {
    if (isMobileLayout(context)) {
      return mobile(child);
    }
    return desktop(child);
  }

  static Widget deviceWidget({
    required Widget mobile,
    required Widget desktop,
    required BuildContext context,
  }) {
    if (isMobileLayout(context)) {
      return mobile;
    }
    return desktop;
  }

  static Y platformWidgetFunction<T, Y>({
    required Y Function(T buildchild) mobile,
    required Y Function(T buildchild) desktop,
    required T function,
  }) {
    if (Platform.isAndroid || Platform.isIOS) {
      return mobile(function);
    }
    return desktop(function);
  }

  static Widget platformWidget({
    required Widget mobile,
    required Widget desktop,
  }) {
    if (Platform.isAndroid || Platform.isIOS) {
      return mobile;
    }
    return desktop;
  }

  static bool get isMobile => Platform.isAndroid || Platform.isIOS;

  static Future<PackageInfo> ensureInitialized() async {
    packageInfo = await PackageInfo.fromPlatform();
    final deviceInfo = DeviceInfoPlugin();
    if (Platform.isAndroid) {
      androidDeviceInfo = await deviceInfo.androidInfo;
      return packageInfo;
    }
    if (Platform.isLinux) {
      linuxDeviceInfo = await deviceInfo.linuxInfo;
      return packageInfo;
    }
    if (Platform.isWindows) {
      windowsDeviceInfo = await deviceInfo.windowsInfo;
    }
    return packageInfo;
  }
}
