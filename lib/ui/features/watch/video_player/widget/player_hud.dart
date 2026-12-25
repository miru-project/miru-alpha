import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

/// Gesture read-out on the video: icon + value, with a level bar for
/// brightness / volume. Icon says what the number is.
class PlayerHud extends StatelessWidget {
  const PlayerHud({
    super.key,
    required this.icon,
    required this.label,
    this.level,
  });

  final Widget icon;
  final String label;

  /// 0..1; null = no bar
  final double? level;

  @override
  Widget build(BuildContext context) {
    final FThemeData(:colors, :style, :typography) = context.theme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0x99000000),
        borderRadius: style.borderRadius.pill,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconTheme.merge(
              data: IconThemeData(size: 20, color: colors.foreground),
              child: icon,
            ),
            const SizedBox(width: 10),
            if (level != null) ...[
              SizedBox(
                width: 96,
                height: 4,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: ColoredBox(
                    color: colors.foreground.withValues(alpha: .3),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: level!.clamp(0.0, 1.0),
                      child: ColoredBox(color: colors.foreground),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Text(
              label,
              style: typography.body.sm.copyWith(
                color: colors.foreground,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "03:21", "1:03:21"
String playerTime(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  final m = two(d.inMinutes.remainder(60));
  final s = two(d.inSeconds.remainder(60));
  return d.inHours > 0 ? '${d.inHours}:$m:$s' : '$m:$s';
}
