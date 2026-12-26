import 'package:window_manager/window_manager.dart';

/// The app window while a video plays.
abstract final class PlayerWindow {
  static bool _entered = false;

  /// Asked of the window: the desktop can end fullscreen by itself.
  static bool get isFullscreen => _window?.isFullScreen ?? false;

  static void toggleFullscreen() {
    final on = !isFullscreen;
    _window?.isFullScreen = on;
    _entered = on;
  }

  /// Undoes only what the player did: a window that came in fullscreen stays.
  static void leave() {
    if (!_entered) return;
    _entered = false;
    _window?.isFullScreen = false;
  }

  static Window? get _window {
    try {
      return WindowManager.instance.getCurrent();
    } on ArgumentError {
      // no native window library (widget tests)
      return null;
    }
  }
}
