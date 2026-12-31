import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/core/scaffold/pane_media.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_content_body.dart';
import 'package:miru_alpha/utils/core/device_util.dart';

/// Video and what belongs to it, shared by loaded / loading / error: canvas
/// on top, [body] under it. A tablet on its side has the episodes in a column
/// of their own, so only what the title is stays under the canvas.
class WatchPageFrame extends StatelessWidget {
  const WatchPageFrame({super.key, required this.canvas, required this.body});

  final Widget canvas;
  final Widget Function(WatchPart part) body;

  static double _listWidth(double screen) => (screen * .34).clamp(340.0, 420.0);

  static double _canvasWidth(BuildContext context, double screen) =>
      DeviceUtil.isTwoPane(context) ? screen - _listWidth(screen) - 1 : screen;

  /// Where the canvas sits on a [screen], for the floating window.
  static Rect canvasOf(BuildContext context, Size screen) {
    final width = _canvasWidth(context, screen.width);
    return Rect.fromLTWH(
      0,
      MediaQuery.paddingOf(context).top,
      width,
      WatchCanvasFrame.height(Size(width, screen.height)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final twoPane = DeviceUtil.isTwoPane(context);
    final page = Column(
      children: [
        WatchCanvasFrame(child: canvas),
        Expanded(child: body(twoPane ? WatchPart.about : WatchPart.all)),
      ],
    );
    if (!twoPane) return page;
    final screen = MediaQuery.widthOf(context);
    final list = _listWidth(screen);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: PaneMedia(
            width: _canvasWidth(context, screen),
            right: false,
            child: page,
          ),
        ),
        SizedBox(
          width: 1,
          child: ColoredBox(color: context.theme.colors.border),
        ),
        SizedBox(
          width: list,
          child: PaneMedia(
            width: list,
            left: false,
            child: SafeArea(
              left: false,
              bottom: false,
              child: body(WatchPart.episodes),
            ),
          ),
        ),
      ],
    );
  }
}

/// Portrait 16:9 canvas. Sits below the status-bar inset (camera cutout), so
/// the chrome keeps the full height and the play disc stays on the video's
/// centre.
class WatchCanvasFrame extends StatelessWidget {
  const WatchCanvasFrame({super.key, required this.child});

  final Widget child;

  /// Short wide windows: the ratio alone is taller than the window.
  static double height(Size screen) =>
      min(screen.width * 9 / 16, screen.height * 0.72);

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
            height: height(size),
            child: child,
          ),
        ),
      ),
    );
  }
}
