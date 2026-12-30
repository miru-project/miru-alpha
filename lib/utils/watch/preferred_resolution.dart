import 'dart:math';
import 'dart:ui';

import 'package:miru_alpha/utils/store/miru_settings.dart';

/// The resolution Anime4K upscales a video to.
class PreferredResolution {
  /// The video's own.
  static const none = 'none';

  /// The screen's.
  static const auto = 'auto';

  static const options = [none, auto, '720', '1080', '1440', '2160'];

  static String get current {
    final stored = MiruSettings.getSetting<String>(SettingKey.playerResolution);
    return options.contains(stored) ? stored! : none;
  }

  /// '1080' => 1080p; the words go through i18n.
  static String title(String option) => int.tryParse(option) == null
      ? 'settings.player.resolution.$option'
      : '${option}p';

  /// How many times larger [video] gets, never smaller. [room]: how often it
  /// fits the screen.
  static double scale(String option, Size video, double room) =>
      max(1, switch (option) {
        auto => room,
        _ => (double.tryParse(option) ?? 0) / _lines(video),
      });

  /// 1920x800 is 1080p with the bars cut off.
  static double _lines(Size size) =>
      max(size.shortestSide, size.longestSide * 9 / 16);
}
