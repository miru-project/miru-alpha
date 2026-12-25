import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/ui/core/widget/miru_tile.dart';
import 'package:miru_alpha/ui/core/widget/swipe_reveal.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_chrome.dart';
import 'package:miru_alpha/ui/features/history/view_models/history_browse_view_model.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/watch/history_label.dart';
import 'package:miru_alpha/ui/core/widget/context_menu.dart';
import 'package:miru_alpha/ui/core/scaffold/page_gutter.dart';

/// One series: cover, where it stopped, source + when. The offline library's
/// row geometry (48×68 cover, [MiruTile] slots).
class HistoryRow extends StatelessWidget {
  const HistoryRow({
    super.key,
    required this.item,
    required this.source,
    required this.onResume,
    required this.actions,
    required this.onRemove,
    required this.openRow,
  });

  final History item;

  /// Source name; null when its extension is gone.
  final String? source;
  final VoidCallback onResume;

  /// Long-press / ⋯ menu.
  final List<ContextMenuAction> Function() actions;
  final VoidCallback onRemove;

  /// Which row shows its swipe action, shared by the list.
  final ValueNotifier<Object?> openRow;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    final muted = typography.body.xs2.copyWith(color: colors.mutedForeground);
    final progress = historyProgress(item);
    return SwipeReveal(
      id: historySeriesKey(item),
      openRow: openRow,
      icon: FLucideIcons.trash2,
      label: 'common.remove'.i18n,
      onAction: onRemove,
      child: ContextMenuRegion(
        label: item.title,
        actions: actions,
        builder: (context, open) => Row(
          children: [
            Expanded(
              child: FTappable(
                onPress: onResume,
                onLongPress: open,
                child: ContextMenuTarget(
                  overhang: const EdgeInsets.only(right: 12),
                  child: MiruTile(
                    padding: const EdgeInsets.fromLTRB(kPageGutter, 8, 0, 8),
                    gap: 12,
                    leading: DownloadCover(
                      url: item.cover ?? '',
                      title: item.title,
                      width: 48,
                      height: 68,
                    ),
                    title: Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typography.body.sm.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _Phrase(
                          lead: historyEpisodeName(item),
                          tail: historyProgressLabel(item),
                          style: muted,
                        ),
                        const SizedBox(height: 4),
                        _Phrase(
                          lead: source ?? 'common.package_not_found'.i18n,
                          tail: _when(context, item.date),
                          style: muted,
                        ),
                        if (progress > 0 && !isHistoryFinished(item)) ...[
                          const SizedBox(height: 6),
                          FDeterminateProgress(
                            value: progress,
                            // Hairline of the row, not a control: 3 vs stock 6.
                            style: const .delta(
                              constraints: BoxConstraints.tightFor(height: 3),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              // Right 0: the button's own 12 is the gutter.
              padding: const EdgeInsets.only(left: 4),
              child: FButton.icon(
                variant: .ghost,
                semanticsLabel: 'home.more_actions'.i18n,
                onPress: open,
                child: Icon(
                  FLucideIcons.ellipsisVertical,
                  color: colors.mutedForeground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "lead · tail": only the lead gives way, the short figure always shows.
class _Phrase extends StatelessWidget {
  const _Phrase({required this.lead, required this.tail, required this.style});

  final String lead;
  final String? tail;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Row(
      children: [
        Flexible(
          child: Text(
            lead,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
        if (tail != null)
          ConstrainedBox(
            // Large text on a narrow phone: the lead keeps a share.
            constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.7),
            child: Text(
              ' · $tail',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
      ],
    ),
  );
}

/// What the section label leaves open: the clock for today / yesterday, else
/// the day, with its year once that differs.
String _when(BuildContext context, DateTime date) {
  final now = DateTime.now();
  final local = date.toLocal();
  final l10n = MaterialLocalizations.of(context);
  return switch (historySectionOf(date, now)) {
    HistorySection.today || HistorySection.yesterday => l10n.formatTimeOfDay(
      TimeOfDay.fromDateTime(local),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    ),
    _ when local.year == now.year => l10n.formatShortMonthDay(local),
    _ => l10n.formatShortDate(local),
  };
}
