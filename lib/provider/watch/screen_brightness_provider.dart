import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/utils/watch/screen_level.dart';
import 'package:screen_brightness/screen_brightness.dart';

/// The phone's own brightness in percent, followed while it changes. Null
/// where it cannot be read.
final systemBrightnessProvider = StreamProvider.autoDispose<int?>((ref) async* {
  if (!kReaderBrightnessSupported) {
    yield null;
    return;
  }
  try {
    yield screenPercentOf(await ScreenBrightness.instance.system);
    yield* ScreenBrightness.instance.onSystemScreenBrightnessChanged.map(
      screenPercentOf,
    );
  } catch (error, stack) {
    logger.fine('brightness read failed', error, stack);
    yield null;
  }
});
