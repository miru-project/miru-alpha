import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/domain/models/tracking.dart';
import 'package:miru_alpha/ui/core/widget/context_menu.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_chrome.dart';
import 'package:miru_alpha/ui/features/tracking/widgets/tracking_labels.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// A title as the service keeps it: how far in and the user's score, at the
/// foot of its cover. Tap finds it in the sources; long-press
/// (right-click on desktop) lists the rest.
class TrackingTile extends StatelessWidget {
  const TrackingTile({
    super.key,
    required this.entry,
    required this.width,
    required this.onOpen,
    required this.actions,
  });

  final DomainTrackingEntry entry;
  final double width;
  final VoidCallback onOpen;
  final List<ContextMenuAction> Function() actions;

  static const _coverRatio = 1.5;
  static const _gap = 8.0;

  /// Cell height at [width]: cover, two title lines.
  static double extentFor(BuildContext context, double width) {
    final style = context.theme.typography.body.xs;
    final line =
        (MediaQuery.textScalerOf(context).scale(style.fontSize ?? 14) *
                (style.height ?? 1.5))
            .ceilToDouble();
    return width * _coverRatio + _gap + line * 2 + 4;
  }

  @override
  Widget build(BuildContext context) {
    final body = context.theme.typography.body;
    return ContextMenuRegion(
      label: entry.title,
      // The title sits under the cover, which is what lifts.
      showLabel: true,
      actions: actions,
      builder: (context, open) => FTappable(
        onPress: onOpen,
        onLongPress: open,
        onSecondaryPress: open,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ContextMenuTarget(
              borderRadius: BorderRadius.circular(4),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Stack(
                  children: [
                    DownloadCover(
                      url: entry.cover ?? '',
                      title: entry.title,
                      width: width,
                      height: width * _coverRatio,
                      fit: BoxFit.cover,
                    ),
                    if (entry.progress != null || entry.score != null)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: _CoverFoot(entry: entry),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: _gap),
            Text(
              entry.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: body.xs.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

/// Where the user is, at the cover's foot: count and score over the bar they
/// belong to, on a shadow of the art so it stays clear above. White, not the
/// theme's colours: it always sits on that shadow.
class _CoverFoot extends StatelessWidget {
  const _CoverFoot({required this.entry});

  final DomainTrackingEntry entry;

  static const _bar = 3.0;
  static const _faint = Color(0xB3FFFFFF);
  static const _shadow = [Shadow(blurRadius: 4, color: Color(0x99000000))];

  @override
  Widget build(BuildContext context) {
    final done = entry.progress;
    final total = entry.total;
    final score = entry.score;
    final finished = done != null && total != null && done >= total;
    final style = context.theme.typography.body.xs2.copyWith(
      color: Colors.white,
      fontWeight: FontWeight.w600,
      height: 1.2,
      shadows: _shadow,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return Semantics(
      label: [
        if (done != null)
          '${'tracking.anilist.progress'.i18n} $done / ${total ?? '?'}',
        if (score != null)
          '${'tracking.anilist.score'.i18n} ${trackingScore(score)}',
      ].join(', '),
      excludeSemantics: true,
      // Growth is capped: it shares a cover's width.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x00000000), Color(0x8C000000), Color(0xD9000000)],
              stops: [0, .5, 1],
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                // Top: the shadow's fade.
                padding: const EdgeInsets.fromLTRB(8, 24, 8, 6),
                child: Row(
                  spacing: 6,
                  children: [
                    Expanded(
                      child: done == null
                          ? const SizedBox.shrink()
                          : FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Row(
                                spacing: 4,
                                children: [
                                  if (finished)
                                    const Icon(
                                      FLucideIcons.check,
                                      size: 12,
                                      color: Colors.white,
                                      shadows: _shadow,
                                    ),
                                  Text.rich(
                                    TextSpan(
                                      text: '$done',
                                      children: [
                                        // Still running: no total to show.
                                        if (total != null)
                                          TextSpan(
                                            text: '/$total',
                                            style: const TextStyle(
                                              color: _faint,
                                            ),
                                          ),
                                      ],
                                    ),
                                    style: style,
                                  ),
                                ],
                              ),
                            ),
                    ),
                    if (score != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 3,
                        children: [
                          const Icon(
                            FLucideIcons.star,
                            size: 11,
                            color: _faint,
                            shadows: _shadow,
                          ),
                          Text(trackingScore(score), style: style),
                        ],
                      ),
                  ],
                ),
              ),
              // On the cover's edge, track included, as on Home's cards; an
              // unstarted title shows the bare track. Finished: the tick.
              if (done != null && total != null && total > 0 && !finished)
                FDeterminateProgress(
                  value: (done / total).clamp(0.0, 1.0),
                  style: const .delta(
                    constraints: BoxConstraints.tightFor(height: _bar),
                    trackDecoration: .value(
                      BoxDecoration(color: Color(0x40FFFFFF)),
                    ),
                    fillDecoration: .value(BoxDecoration(color: Colors.white)),
                  ),
                )
              else
                // Same baseline as covers with a bar.
                const SizedBox(height: _bar),
            ],
          ),
        ),
      ),
    );
  }
}
