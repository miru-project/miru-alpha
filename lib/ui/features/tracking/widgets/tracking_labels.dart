import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/domain/models/tracking.dart';
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

String trackingMediaLabel(TrackingMedia media) =>
    'tracking.media.${media.name}'.i18n;

/// Worded after the kind: Watching / Reading.
String trackingListLabel(TrackingList list, TrackingMedia media) {
  final reading = media == TrackingMedia.manga;
  return switch (list) {
    TrackingList.current =>
      reading ? 'tracking.anilist.reading' : 'tracking.anilist.watching',
    TrackingList.repeating =>
      reading ? 'tracking.anilist.re-reading' : 'tracking.anilist.re-watching',
    TrackingList.planning => 'tracking.anilist.planning',
    TrackingList.paused => 'tracking.anilist.hold-on',
    TrackingList.completed => 'tracking.anilist.completed',
    TrackingList.dropped => 'tracking.anilist.dropped',
    TrackingList.watchlist ||
    TrackingList.favorite ||
    TrackingList.rated => 'tracking.list.${list.name}',
  }.i18n;
}

/// 8 / 8.5, without a trailing ".0".
String trackingScore(double score) =>
    score % 1 == 0 ? '${score.toInt()}' : '$score';

/// Icon, one line on the state, one way on.
class TrackingBlock extends StatelessWidget {
  const TrackingBlock({
    super.key,
    this.icon,
    required this.title,
    this.hint,
    this.action,
    this.onAction,
    this.secondary,
    this.onSecondary,
  });

  /// Null = busy.
  final IconData? icon;
  final String title;
  final String? hint;
  final String? action;
  final VoidCallback? onAction;
  final String? secondary;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final body = context.theme.typography.body;
    final desktop = !DeviceUtil.isMobileLayout(context);
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Padding(
        // Bottom: clears the nav bar.
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 96),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon case final icon? when desktop)
              // As on desktop History and Favorites.
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: colors.muted,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 24, color: colors.mutedForeground),
              )
            else if (icon case final icon?)
              Icon(icon, size: 40, color: colors.mutedForeground)
            else
              const FCircularProgress(),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: body.md.copyWith(fontWeight: FontWeight.w600),
            ),
            if (hint case final hint?) ...[
              const SizedBox(height: 4),
              Text(
                hint,
                textAlign: TextAlign.center,
                style: body.sm.copyWith(color: colors.mutedForeground),
              ),
            ],
            if (action case final action?) ...[
              const SizedBox(height: 16),
              FButton(
                size: desktop ? .sm : .md,
                mainAxisSize: .min,
                onPress: onAction,
                // Large text wraps instead of overflowing.
                child: Flexible(
                  child: Text(action, textAlign: TextAlign.center),
                ),
              ),
            ],
            if (secondary case final secondary?) ...[
              const SizedBox(height: 8),
              FButton(
                variant: .ghost,
                size: desktop ? .sm : .md,
                mainAxisSize: .min,
                onPress: onSecondary,
                // Large text wraps instead of overflowing.
                child: Flexible(
                  child: Text(secondary, textAlign: TextAlign.center),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
