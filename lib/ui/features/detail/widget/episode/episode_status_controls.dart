import 'package:material_ui/material_ui.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/core/widget/pulsing_dot.dart';

/// The loading shell's trailing pill on the resolving row: pulsing dot +
/// "Loading" on an accent badge. Non-interactive — the row itself is the
/// tap target while the watch request resolves.
class EpisodeResolvingPill extends StatelessWidget {
  const EpisodeResolvingPill({super.key, required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    return FBadge(
      variant: .primary,
      style: .delta(
        decoration: DecorationDelta.shapeDelta(color: accent.withAlpha(38)),
        labelTextStyle: TextStyleDelta.delta(
          color: accent,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
        padding: EdgeInsetsGeometryDelta.value(
          const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PulsingDot(color: accent, size: 5),
          const SizedBox(width: 5),
          Text('watch.loading_badge'.i18n),
        ],
      ),
    );
  }
}

/// The error shell's trailing retry control on the failed row — the mock's
/// outline "Retry" button keyed to the error color.
class EpisodeRetryButton extends StatelessWidget {
  const EpisodeRetryButton({
    super.key,
    required this.onRetry,
    required this.color,
  });

  final VoidCallback? onRetry;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return FTappableGroup.isolate(
      child: FButton(
        variant: .outline,
        size: .xs,
        mainAxisSize: .min,
        onPress: onRetry,
        style: .delta(
          contentStyle: .delta(
            // 36px floor: the family floor of this list's controls. The
            // suffix slot narrows with the row (long titles + the Failed
            // badge on 320-wide phones) — a 40px floor overflowed it.
            constraints: const BoxConstraints(minHeight: 36),
          ),
        ),
        // No prefix icon: the tile's suffix slot narrows with the row
        // (long titles + the Failed badge) and the icon+text pair
        // overflowed it by 10px on 320-wide phones.
        child: Text(
          'search.retry'.i18n,
          style: context.theme.typography.body.xs.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
