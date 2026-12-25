import 'dart:io' show Platform;
import 'dart:math' as math;

/// Whether the reader may hand the screen brightness to the platform.
///
/// The Linux screen-brightness plugin drives X11/RandR, and under the Flutter
/// 3.50 engine a native failure in it takes the whole app down before the
/// Dart-side try/catch can see anything — every reader SIGSEGV of 2026-11-16
/// died inside this call chain (the X11 auth error preceded each one), while
/// reader ran perfectly with the call isolated out. The readers skip the
/// platform call on Linux; the brightness controls still manage the stored
/// state, and the platform call returns when the plugin is safe again.
// ignore: constant_identifier_names
final bool kReaderBrightnessSupported = !Platform.isLinux;

/// The percent the phone's own brightness slider shows, and the raw level the
/// screen takes (0..1).
///
/// Android's slider is not linear in light: AOSP's `BrightnessUtils` puts it on
/// the HLG curve, so a raw 0.2 is already near 70 % there. Percent of the raw
/// level would name another number than the phone, and never get dark. Other
/// platforms report their slider's value as it is.
int screenPercentOf(double level, {bool? curved}) {
  final at = (curved ?? Platform.isAndroid)
      ? _toSlider(level.clamp(0.0, 1.0))
      : level;
  return (at * 100).round().clamp(0, 100);
}

double screenLevelOf(int percent, {bool? curved}) {
  final at = (percent / 100).clamp(0.0, 1.0);
  return (curved ?? Platform.isAndroid) ? _toLevel(at) : at;
}

/// Android's dimmest step: 0 % is as dark as the phone goes, never off.
const _floor = 1 / 255;

const _r = 0.5;
const _a = 0.17883277;
const _b = 0.28466892;
const _c = 0.55991073;

double _toSlider(double level) {
  final light = math.max(0.0, (level - _floor) / (1 - _floor)) * 12;
  return light <= 1 ? math.sqrt(light) * _r : _a * math.log(light - _b) + _c;
}

double _toLevel(double slider) {
  final light = slider <= _r
      ? math.pow(slider / _r, 2).toDouble()
      : math.exp((slider - _c) / _a) + _b;
  return (_floor + (1 - _floor) * light / 12).clamp(_floor, 1.0);
}
