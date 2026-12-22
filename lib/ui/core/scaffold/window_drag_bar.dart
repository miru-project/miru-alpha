import 'package:flutter/widgets.dart';
import 'package:window_manager/window_manager.dart';

/// Title-bar strip that moves the window from anywhere on it.
///
/// Double-click (maximize) and the system menu live on a layer BEHIND
/// [child]: as an ancestor, [DragToMoveArea]'s double-tap recognizer holds
/// every click on the bar's controls for the double-tap timeout (300ms).
/// Passive content (labels) should ignore pointers to fall through to it.
class WindowDragBar extends StatelessWidget {
  const WindowDragBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      // not const: the package's constructor fails const evaluation
      // ignore: prefer_const_constructors
      Positioned.fill(child: DragToMoveArea(child: SizedBox.expand())),
      GestureDetector(
        onPanStart: (_) => WindowManager.instance.getCurrent()?.startDragging(),
        child: child,
      ),
    ],
  );
}
