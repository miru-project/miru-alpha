import 'dart:math';

import 'package:flutter/widgets.dart';

/// Portrait 16:9 canvas shared by loaded / loading / error. Sits below the
/// status-bar inset (camera cutout), so the chrome keeps the full height and
/// the play disc stays on the video's centre.
class WatchCanvasFrame extends StatelessWidget {
  const WatchCanvasFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return ColoredBox(
      color: const Color(0xFF000000),
      child: Padding(
        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
        child: MediaQuery.removePadding(
          context: context,
          removeTop: true,
          child: SizedBox(
            width: size.width,
            // short wide windows: the ratio alone is taller than the window
            height: min(size.width * 9 / 16, size.height * 0.72),
            child: child,
          ),
        ),
      ),
    );
  }
}
