import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/core/widget/miru_card.dart';
import 'package:miru_alpha/ui/core/widget/small_badge.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_chrome.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/download/size_format.dart';

/// One series' worth of queued work on the Full Queue screen: the batch is
/// the reorder, pause and remove unit, with its per-episode samples one tap
/// deeper.
/// The badge label for a batch with failed units.
///
/// The count comes first, then the dominant reason — the reason the most
/// failed units share. A batch whose episodes failed for two different
/// reasons shows the more common one and leaves the detail to the
/// expanded rows.
String _issueLabel(DownloadQueueBatch batch) {
  final count = batch.issues;
  final label = count == 1
      ? 'download.batch_issues_one'.i18n
      : 'download.batch_issues'.i18n.fill({'count': '$count'});
  final reasons = <String, int>{};
  for (final sample in batch.samples) {
    final reason = sample.errorText?.trim();
    if (reason == null || reason.isEmpty) continue;
    reasons.update(reason, (n) => n + 1, ifAbsent: () => 1);
  }
  if (reasons.isEmpty) return label;
  final top = reasons.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  // The reason is SHORTENED, not truncated. The backend's free-form text
  // ("Link expired", "Rate limited") is mapped to a short word, because
  // "3 issues · Link expired" did not fit beside the title and an
  // ellipsised reason ("Link ex...") hides the actionable part. The full
  // text is on the expanded rows.
  final reason = _shortReason(top.first.key);
  return '$label · $reason';
}

/// A short word for a failure reason.
///
/// The backend's error text is free-form ("Link expired", "Rate limited",
/// "write error: ..."), and the badge beside the title has room for about
/// twenty characters in total. These two cases cover what the downloader
/// actually reports; anything else falls back to a generic word, with the
/// full text on the expanded row.
String _shortReason(String reason) {
  final lower = reason.toLowerCase();
  if (lower.contains('expired')) return 'Expired';
  if (lower.contains('rate limit') || lower.contains('ratelimit')) {
    return 'Rate limit';
  }
  if (lower.contains('not found') || lower.contains('404')) return 'Not found';
  if (lower.contains('timeout')) return 'Timed out';
  if (lower.contains('network')) return 'Network';
  return 'Failed';
}

class DownloadBatchCard extends StatelessWidget {
  const DownloadBatchCard({
    super.key,
    required this.index,
    required this.batch,
    required this.selectMode,
    required this.selected,
    required this.onToggleExpanded,
    required this.onToggleSelected,
    required this.onMoveTop,
    required this.onTogglePaused,
    required this.onRetryBatch,
    required this.onRemoveBatch,
    required this.onSwitchSource,
    required this.onRemoveSample,
  });

  /// 0-based position in the queue; the badge shows `#1` for the first row.
  final int index;
  final DownloadQueueBatch batch;
  final bool selectMode;
  final bool selected;
  final VoidCallback onToggleExpanded;
  final VoidCallback onToggleSelected;
  final VoidCallback onMoveTop;
  final VoidCallback onTogglePaused;

  /// Re-queue every failed unit in this batch.
  ///
  /// A failed batch needs this: the pause/play control that every other
  /// batch has is meaningless on a batch whose links have expired, and it
  /// left the user with a global "Retry all" as the only way out.
  final VoidCallback onRetryBatch;
  final VoidCallback onRemoveBatch;
  final ValueChanged<DownloadQueueSample> onSwitchSource;
  final ValueChanged<DownloadQueueSample> onRemoveSample;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final colors = context.theme.colors;
    final showSamples = batch.expanded;
    return MiruCard(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                if (selectMode)
                  _BatchCheckbox(selected: selected, onToggle: onToggleSelected)
                else
                  _RankBadge(index: index),
                const SizedBox(width: 8),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: selectMode ? onToggleSelected : onToggleExpanded,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                batch.title,
                                // TWO lines. A series name is the one thing
                                // a user scans the queue for, and a single
                                // line cut it to "Mushoku T..." — the
                                // ellipsis ate the part that identifies it.
                                // Two lines keeps the whole name; the card
                                // grows by one line when it has to.
                                //
                                // The TITLE is the flexible one, so the
                                // badge beside it keeps its full label.
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: typography.body.xs,
                              ),
                            ),
                            if (batch.issues > 0) ...[
                              const SizedBox(width: 6),
                              // The badge is a DOOR: tapping it expands the
                              // batch so the user can see WHICH episodes
                              // failed and retry one of them. A badge that
                              // only counted forced a blind "Retry all".
                              //
                              // The badge carries the REASON, not just a
                              // count. A collapsed row that says only "3
                              // issues" made the user expand it to learn
                              // what went wrong, and the hub's banner was
                              // the only place that said why. The reason
                              // is already on the failed samples, so the
                              // row can answer it in place.
                              //
                              // FLEXIBLE: the label carries a reason now
                              // ("3 issues · Link expired"), so in a narrow
                              // card it has to be able to give ground to
                              // the title instead of overflowing the row.
                              Flexible(
                                child: SmallBadge(
                                  dense: true,
                                  label: _issueLabel(batch),
                                  labelColor: colors.error,
                                  onPress: selectMode ? null : onToggleExpanded,
                                ),
                              ),
                            ],
                            // A PAUSED batch needs its own badge. The play
                            // glyph on the right said "paused", but a glyph
                            // that far from the title is read last, and
                            // until then a paused batch looked exactly like
                            // a queued one — two states the user has to
                            // tell apart at a glance.
                            if (batch.paused && batch.issues == 0) ...[
                              const SizedBox(width: 6),
                              SmallBadge(
                                dense: true,
                                label: 'download.batch_paused'.i18n,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                '${_subtitle(batch)} · ${batch.extLabel}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: typography.body.xs2.copyWith(
                                  color: colors.mutedForeground,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            SmallBadge(label: batch.formatLabel, dense: true),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (!selectMode) ...[
                  // The gap before the first button matches the gap between
                  // the buttons: a 4px gap on one side and 8px on the other
                  // reads as a misalignment, not a rhythm.
                  //
                  // The 12px is BETWEEN THE TAP BOXES, not between the
                  // glyphs. The forui icon button's box is the full 44px
                  // with a 16px glyph centred in it, so at an 8px gap the
                  // two boxes still OVERLAPPED by 2px (the live dump showed
                  // the move button ending at x=756 and the retry button
                  // starting at x=754) and a tap near the boundary hit the
                  // wrong action. 12px leaves 8px of real separation.
                  const SizedBox(width: 12),
                  if (index > 0)
                    FButton.icon(
                      variant: .ghost,
                      size: .sm,
                      style: kDownloadIconButtonStyle,
                      onPress: onMoveTop,
                      semanticsLabel: 'download.move_to_top'.i18n.fill({
                        'title': batch.title,
                      }),
                      child: Icon(
                        FLucideIcons.arrowUpToLine,
                        size: 16,
                        color: colors.mutedForeground,
                      ),
                    ),
                  // No expand chevron: the header itself toggles, and a third
                  // 44px button squeezed the title into a dozen characters.
                  //
                  // The gap between the two buttons is deliberate: adjacent
                  // 44px targets with no separation are one mis-tap apart.
                  const SizedBox(width: 12),
                  // A FAILED batch gets a RETRY button, not a pause
                  // button. Pausing a batch whose links have expired is
                  // meaningless, and it left the only recovery path on the
                  // hub's global "Retry all" — so a user sitting on the
                  // queue page had to go back to fix one row.
                  if (batch.issues > 0)
                    FButton.icon(
                      // An OUTLINED button, not a ghost one. The retry is
                      // the row's recovery action, and a ghost button with
                      // a red glyph is too quiet to read as the way out of
                      // a failed download.
                      variant: .outline,
                      size: .sm,
                      style: kDownloadIconButtonStyle,
                      onPress: onRetryBatch,
                      semanticsLabel: 'download.retry_batch'.i18n.fill({
                        'title': batch.title,
                      }),
                      child: Icon(
                        FLucideIcons.rotateCcw,
                        size: 16,
                        color: colors.error,
                      ),
                    )
                  else
                    FButton.icon(
                      variant: .ghost,
                      size: .sm,
                      style: kDownloadIconButtonStyle,
                      onPress: onTogglePaused,
                      semanticsLabel:
                          (batch.paused
                                  ? 'download.resume_batch'.i18n
                                  : 'download.pause_batch'.i18n)
                              .fill({'title': batch.title}),
                      child: Icon(
                        batch.paused ? FLucideIcons.play : FLucideIcons.pause,
                        size: 16,
                        color: colors.mutedForeground,
                      ),
                    ),
                ],
              ],
            ),
          ),
          if (showSamples && batch.samples.isNotEmpty)
            Container(
              decoration: BoxDecoration(
                color: colors.background,
                border: Border(top: BorderSide(color: colors.border)),
              ),
              child: Column(
                children: [
                  for (final sample in batch.samples)
                    _BatchSampleRow(
                      sample: sample,
                      parentExtLabel: batch.extLabel,
                      parentFormatLabel: batch.formatLabel,
                      onSwitchSource: () => onSwitchSource(sample),
                      onRemove: () => onRemoveSample(sample),
                    ),
                  if (batch.count > batch.samples.length)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'download.more_in_batch'.i18n.fill({
                                'count':
                                    '${batch.count - batch.samples.length}',
                              }),
                              style: typography.body.xs2.copyWith(
                                color: colors.mutedForeground,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static String _subtitle(DownloadQueueBatch batch) => 'download.batch_subtitle'
      .i18n
      .fill({
        'count': '${batch.count}',
        // The size carries ITS OWN unit: a manga batch's total is a page
        // count, so "240 B" would be wrong.
        'size': batch.sizeLabel.isEmpty
            ? formatBytes(batch.sizeBytes)
            : batch.sizeLabel,
      });
}

/// The batch's position in the queue.
///
/// forui FIRST: this is [SmallBadge] -- the app's [FBadge] wrapper -- not a
/// hand-rolled container. The SizedBox only pins the badge to the design's
/// square footprint (28 x 28); the badge itself, its surface, its radius
/// and its label all come from the primitive.
class _RankBadge extends StatelessWidget {
  const _RankBadge({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    return SquareBadge(
      label: '#${index + 1}',
      size: 28,
      variant: FBadgeVariant.outline,
    );
  }
}

class _BatchCheckbox extends StatelessWidget {
  const _BatchCheckbox({required this.selected, required this.onToggle});

  final bool selected;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: Center(
        child: FCheckbox(
          value: selected,
          semanticsLabel: 'common.select'.i18n,
          onChange: (_) => onToggle(),
        ),
      ),
    );
  }
}

class _BatchSampleRow extends StatelessWidget {
  const _BatchSampleRow({
    required this.sample,
    required this.parentExtLabel,
    required this.parentFormatLabel,
    required this.onSwitchSource,
    required this.onRemove,
  });

  final DownloadQueueSample sample;

  /// The batch's own source and format. A child whose pair matches drops
  /// them from its line — the header already says them.
  final String parentExtLabel;
  final String parentFormatLabel;

  final VoidCallback onSwitchSource;
  final VoidCallback onRemove;

  String get _sourceLine =>
      sample.extLabel == parentExtLabel &&
          sample.formatLabel == parentFormatLabel
      ? ''
      : '${sample.extLabel} · ${sample.formatLabel}';

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final colors = context.theme.colors;
    final failed = sample.failed;
    return Padding(
      padding: const EdgeInsets.fromLTRB(40, 10, 12, 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // The unit label ("Ep 15") is short, but it still has to
                    // be able to give way: the "Switch source" button can
                    // leave this column barely 54px, and a fixed-width
                    // label would overflow the row.
                    Flexible(
                      child: Text(
                        sample.unit,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: typography.body.xs2,
                      ),
                    ),
                    // The source and format take what is left: they are what
                    // a failed link is diagnosed from.
                    //
                    // The batch header already declares its own source and
                    // format, so repeating them on every child row buried
                    // the per-unit state under identical text. A child that
                    // matches its parent drops them; one that differs (a
                    // fallback source, a different quality) keeps them,
                    // because that difference is the diagnosis.
                    if (_sourceLine.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Flexible(
                        flex: 2,
                        child: Text(
                          _sourceLine,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.body.xs2.copyWith(
                            color: colors.mutedForeground,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  failed
                      ? '${sample.errorText ?? ''} · ${sample.sizeLabel.isEmpty ? formatBytes(sample.sizeBytes) : sample.sizeLabel}'
                      : 'download.waiting'.i18n.fill({
                          // The size carries ITS OWN unit: a manga chapter's
                          // total is a page count, so "120 B" would be wrong.
                          'size': sample.sizeLabel.isEmpty
                              ? formatBytes(sample.sizeBytes)
                              : sample.sizeLabel,
                        }),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.body.xs2.copyWith(
                    color: failed ? colors.error : colors.mutedForeground,
                  ),
                ),
                if (failed) ...[
                  const SizedBox(height: 10),
                  // The recovery and the destructive action sit on their OWN
                  // line: beside the text they shared a row with an
                  // Expanded column, which took the slack and squeezed the
                  // two 44px boxes into each other -- a thumb aimed at the X
                  // landed on the source switch.
                  Row(
                    children: [
                      // forui's FButton wraps its content in an FTappable
                      // that takes the FULL width it is offered, so the
                      // button's own tap box reached under the X beside it.
                      // A fixed width keeps the two boxes apart.
                      //
                      // The LABEL inside gets the same treatment: it is
                      // wrapped in a tight Flexible so it ellipsises to fit
                      // the button's content box instead of overflowing it.
                      // Without that, 'Switch source' needed 108.466px of a
                      // 108px box and Flutter painted its yellow-and-black
                      // overflow banner across the chip.
                      SizedBox(
                        // 144 fits the 'Switch source' label plus the
                        // button's own 24px of horizontal padding. At 132
                        // the content box was 108 and the label needed
                        // 108.466, so it ellipsised to 'Switch sour...'.
                        width: 144,
                        child: FButton(
                          variant: .outline,
                          size: .sm,
                          mainAxisSize: .min,
                          onPress: onSwitchSource,
                          builder:
                              (
                                context,
                                style,
                                textStyle,
                                iconStyle,
                                progressStyle,
                                child,
                              ) => Flexible(
                                fit: FlexFit.tight,
                                child: Text(
                                  'download.switch_source'.i18n,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      FButton.icon(
                        variant: .ghost,
                        size: .sm,
                        style: kDownloadIconButtonStyle,
                        onPress: onRemove,
                        semanticsLabel: 'download.remove_from_queue'.i18n.fill({
                          'title': sample.unit,
                        }),
                        child: Icon(
                          FLucideIcons.x,
                          size: 16,
                          color: colors.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
