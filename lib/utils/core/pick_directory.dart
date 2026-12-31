import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:miru_alpha/utils/core/miru_directory.dart';

/// System folder picker, opened at [initial]. Null when closed, empty when the
/// picked folder has no path the app could write to.
Future<String?> pickDirectoryPath(String initial) async {
  // Android: file_picker's dir intent carries no initial location (its
  // Dart API drops initialDirectory on pickDirectory), so the system
  // picker never opened at the saved path. The MainActivity shim starts
  // the same SAF picker with the URI built from the stored path and
  // returns the picked tree URI; every other platform uses the plugin.
  // It needs a start: Download, where Android lets apps write.
  if (Platform.isAndroid) {
    try {
      final raw = await const MethodChannel('miru.alpha/pickDirectory')
          .invokeMethod<String>('pick', {
            'initialPath': initial.isEmpty
                ? '/storage/emulated/0/Download'
                : initial,
          });
      return raw == null
          ? null
          : directoryPickerUriToPath(Uri.parse(raw)) ?? '';
    } on PlatformException {
      return null;
    } on MissingPluginException {
      // Older build without the shim: fall through to the plugin.
    }
  }
  final result = await FilePicker.pickDirectory(
    initialDirectory: initial.isEmpty ? null : initial,
  );
  return result == null ? null : directoryPickerUriToPath(result) ?? '';
}
