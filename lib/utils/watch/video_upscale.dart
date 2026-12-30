import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:collection/collection.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/watch/preferred_resolution.dart';

/// What Anime4K does to a video: lines are recovered, then the x2 network
/// runs [doublings] times. [size] is drawn, in pixels.
typedef UpscalePlan = ({Size size, int doublings});

/// Anime4K loads (its own CNN files), lightest first.
enum VideoUpscale {
  off(null),
  light('s'),
  medium('m'),
  heavy('l'),
  extreme('vl');

  const VideoUpscale(this._file);

  final String? _file;

  /// In the order they run. The second doubling has four times the pixels:
  /// always the light file, as in Anime4K's own presets.
  List<String> assets(int doublings) => [
    if (_file != null) ...[
      'assets/shaders/anime4k/restore_cnn_$_file.glsl',
      if (doublings > 0) 'assets/shaders/anime4k/upscale_cnn_x2_$_file.glsl',
      if (doublings > 1) 'assets/shaders/anime4k/upscale_cnn_x2_s.glsl',
    ],
  ];

  String get title => 'settings.player.upscale.$name.name';
  String get information => 'settings.player.upscale.$name.information';

  /// patches/fvp-*.patch draws shaders on these only
  static bool get supported =>
      Platform.isLinux || Platform.isAndroid || Platform.isWindows;

  static VideoUpscale current() {
    final name = MiruSettings.getSetting<String>(SettingKey.playerUpscale);
    return values.firstWhereOrNull((e) => e.name == name) ?? off;
  }

  /// Longest side drawn: more than 4K is too much for phones.
  static const _longest = 4096.0;

  /// How to treat [video] on [screen] (both in pixels) for [resolution], a
  /// [PreferredResolution] option. Null = the video is sharper than the
  /// screen, nothing would be seen. [rotates]: a phone turns to the video's
  /// side.
  static UpscalePlan? plan(
    Size video,
    Size screen, {
    String resolution = PreferredResolution.none,
    bool rotates = false,
  }) {
    if (video.isEmpty || screen.isEmpty) return null;
    double fit(Size s) => min(s.width / video.width, s.height / video.height);
    var room = fit(screen);
    if (rotates) room = max(room, fit(screen.flipped));
    if (room < 0.8) return null;
    final scale = min(
      PreferredResolution.scale(resolution, video, room),
      _longest / video.longestSide,
    );
    // the x2 files skip themselves below 1.2x of what they get
    if (scale <= 1.2) return (size: video, doublings: 0);
    return (
      size: Size(
        (video.width * scale).roundToDouble(),
        (video.height * scale).roundToDouble(),
      ),
      doublings: scale > 2.4 ? 2 : 1,
    );
  }
}
