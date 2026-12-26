/// What the phone's and the desktop's History pages share.
library;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/extension_page_notifier_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/ui/features/history/view_models/history_browse_view_model.dart';
import 'package:miru_alpha/ui/features/home/widget/desktop_dashboard/display_title.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/watch/history_label.dart';

/// Everything a History page draws: one row per series, what the filters
/// leave of them, the sources by package.
typedef HistoryBrowseData = ({
  List<History> rows,
  HistoryBrowseResult result,
  Map<String, ExtensionMeta> sources,

  /// The filter as applied.
  HistoryFilter filter,
});

/// [type]: the desktop top bar's, in place of the page's own.
HistoryBrowseData useHistoryBrowse(WidgetRef ref, {ExtensionType? type}) {
  final history = ref.watch(historyPageProvider.select((s) => s.history));
  final meta = ref.watch(extensionPageProvider.select((s) => s.metaData));
  final own = ref.watch(historyBrowseProvider);
  final sources = useMemoized(() => {for (final m in meta) m.packageName: m}, [
    meta,
  ]);
  final rows = useMemoized(() => consolidateLatestBySeries(history), [history]);
  final filter = useMemoized(() {
    if (type == null) return own;
    final all = type == ExtensionType.all;
    return HistoryFilter(
      query: own.query,
      type: all ? null : type,
      status: own.status,
      // A source with nothing of this type would leave the page empty.
      package:
          all ||
              rows.any(
                (h) => h.package == own.package && h.extensionType == type,
              )
          ? own.package
          : null,
    );
  }, [own, type, rows]);
  final result = useMemoized(
    () => browseHistory(
      rows,
      filter,
      sourceName: (package) => sources[package]?.name ?? package,
      now: DateTime.now(),
    ),
    [rows, filter, sources],
  );
  return (rows: rows, result: result, sources: sources, filter: filter);
}

/// Rows or covers, remembered.
(bool, ValueChanged<bool>) useHistoryGrid() {
  final grid = useState(
    MiruSettings.getSetting<String>(SettingKey.historyLayout) == 'grid',
  );
  return (
    grid.value,
    (value) {
      grid.value = value;
      MiruSettings.setSettingSync(
        SettingKey.historyLayout,
        value ? 'grid' : 'list',
      );
    },
  );
}

/// Flat, so a list builds lazily: each section, then its rows.
List<Object> historyEntries(HistoryBrowseResult result) => [
  for (final MapEntry(:key, :value) in result.sections.entries) ...[
    key,
    ...value,
  ],
];

String historySectionLabel(HistorySection section) => switch (section) {
  HistorySection.today => 'history_tools.today'.i18n,
  HistorySection.yesterday => 'common.yesterday'.i18n,
  HistorySection.last7Days => 'history_tools.last_7_days'.i18n,
  HistorySection.last30Days => 'history_tools.last_30_days'.i18n,
  HistorySection.earlier => 'history_tools.earlier'.i18n,
};

String historyStatusLabel(HistoryStatus status) => switch (status) {
  HistoryStatus.inProgress => 'history_tools.in_progress'.i18n,
  HistoryStatus.finished => 'home.finished'.i18n,
};

/// "lead · tail": only the lead gives way, the short figure always shows.
class HistoryPhrase extends StatelessWidget {
  const HistoryPhrase({
    super.key,
    required this.lead,
    required this.tail,
    required this.style,
  });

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
String historyWhen(BuildContext context, DateTime date) {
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

/// The day alone, for places without a section heading.
String historyDay(BuildContext context, DateTime date) =>
    switch (historySectionOf(date, DateTime.now())) {
      final section && (HistorySection.today || HistorySection.yesterday) =>
        historySectionLabel(section),
      _ => historyWhen(context, date),
    };

/// The episode under a cleaned title. Torrent sources name both after the
/// release: the number alone then, not the same line twice.
String historyEpisodeLine(History item) {
  final name = displayTitle(historyEpisodeName(item));
  if (name != displayTitle(item.title)) return name;
  final number = historyEpisodeNumber(item);
  return number == null ? name : 'home.episode_chip'.fill({'n': number});
}
