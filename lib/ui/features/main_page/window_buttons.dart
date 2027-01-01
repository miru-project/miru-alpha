import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/features/main_page/shell_frame.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:window_manager/window_manager.dart';

/// Minimise / maximise / close at the header's right edge: full bar height,
/// flush to the window corner.
class WindowButtons extends StatelessWidget {
  const WindowButtons({super.key});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _WindowButton(
        icon: FLucideIcons.minus,
        label: 'accessibility.window_minimize'.i18n,
        onPress: () => WindowManager.instance.getCurrent()?.minimize(),
      ),
      _WindowButton(
        icon: FLucideIcons.square,
        label: 'accessibility.window_maximize'.i18n,
        iconSize: 13,
        onPress: () {
          final window = WindowManager.instance.getCurrent();
          if (window == null) return;
          window.isMaximized ? window.unmaximize() : window.maximize();
        },
      ),
      _WindowButton(
        icon: FLucideIcons.x,
        label: 'common.close'.i18n,
        close: true,
        onPress: () => WindowManager.instance.getCurrent()?.close(),
      ),
    ],
  );
}

class _WindowButton extends StatelessWidget {
  const _WindowButton({
    required this.icon,
    required this.label,
    required this.onPress,
    this.iconSize = 16,
    this.close = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPress;
  final double iconSize;

  /// Red under the pointer.
  final bool close;

  static const double _width = 40;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return FTappable(
      semanticsLabel: label,
      onPress: onPress,
      builder: (context, states, _) {
        final active =
            states.contains(FTappableVariant.hovered) ||
            states.contains(FTappableVariant.pressed);
        return Container(
          width: _width,
          alignment: Alignment.center,
          color: !active
              ? null
              : close
              ? colors.destructive
              : shellSelectedColor(colors),
          child: Icon(
            icon,
            size: iconSize,
            color: !active
                ? colors.mutedForeground
                : close
                ? colors.destructiveForeground
                : colors.foreground,
          ),
        );
      },
    );
  }
}
