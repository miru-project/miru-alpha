import 'dart:math' as math;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/domain/models/tracking.dart';
import 'package:miru_alpha/provider/tracking/tracker_provider.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/core/widget/context_menu.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/desktop_library.dart';
import 'package:miru_alpha/ui/features/tracking/view_models/tracking_view_model.dart';
import 'package:miru_alpha/ui/features/tracking/widgets/desktop_tracking_tile.dart';
import 'package:miru_alpha/ui/features/tracking/widgets/desktop_tracking_toolbar.dart';
import 'package:miru_alpha/ui/features/tracking/widgets/tracker_menu.dart';
import 'package:miru_alpha/ui/features/tracking/widgets/tracking_actions.dart';
import 'package:miru_alpha/ui/features/tracking/widgets/tracking_labels.dart';
import 'package:miru_alpha/ui/features/tracking/widgets/tracking_states.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

const _gutter = 20.0;
const TrackingLists _none = {};

/// Desktop Tracking: the phone's lists and filters in the frame of desktop
/// History. The title scrolls away, the filters stay.
class TrackingDesktopView extends HookConsumerWidget {
  const TrackingDesktopView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(trackingBrowseProvider);
    final notifier = ref.read(trackingBrowseProvider.notifier);
    final tracker = filter.tracker;
    final user = ref.watch(trackerAccountProvider(tracker.id)).value;
    final library = ref.watch(trackerLibraryProvider(tracker.id, filter.media));
    final lists = library.value ?? _none;
    final result = useMemoized(
      () => browseTracking(lists, list: filter.list, query: filter.query),
      [lists, filter.list, filter.query],
    );
    final scroll = useScrollController();
    final titleExtent = MediaQuery.textScalerOf(context).scale(40) + 26;

    // New results start at the top, under the pinned filters.
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scroll.hasClients && scroll.offset > titleExtent) {
          scroll.jumpTo(titleExtent);
        }
      });
      return null;
    }, [tracker.id, filter.media, filter.list, filter.query]);

    final standIn = user == null
        ? TrackingSignedOut(filter: filter)
        : trackingStandIn(
            filter: filter,
            library: library,
            result: result,
            onRetry: () => reloadTracking(ref, filter),
            onClear: notifier.clear,
          );

    return MiruScaffold.desktop(
      body: CustomScrollView(
        controller: scroll,
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              height: titleExtent,
              padding: const EdgeInsets.fromLTRB(_gutter, 10, _gutter, 16),
              child: Row(
                children: [
                  Expanded(
                    child: DesktopLibraryHeader(
                      title: 'tracking.title'.i18n,
                      count: result.counts.isEmpty
                          ? null
                          : titleCountLabel(_titles(lists)),
                    ),
                  ),
                  if (user != null) ...[
                    _RefreshButton(
                      busy: library.isLoading && library.value != null,
                      onPress: () => reloadTracking(ref, filter),
                    ),
                    const SizedBox(width: 8),
                  ],
                  TrackerMenuButton(
                    trackers: ref.watch(trackersProvider),
                    selected: tracker,
                    account: user,
                    onChanged: notifier.setTracker,
                    onLogout: () => confirmTrackerLogout(context, ref, tracker),
                  ),
                ],
              ),
            ),
          ),
          if (user != null)
            PinnedHeaderSliver(
              child: ColoredBox(
                color: context.theme.colors.background,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(_gutter, 0, _gutter, 8),
                  child: DesktopTrackingToolbar(
                    filter: filter,
                    counts: result.counts,
                  ),
                ),
              ),
            ),
          if (standIn != null)
            standIn
          else ...[
            for (final MapEntry(key: list, value: entries)
                in result.sections.entries) ...[
              SliverToBoxAdapter(
                child: _SectionTitle(
                  label: trackingListLabel(list, filter.media),
                  count: entries.length,
                ),
              ),
              _Covers(
                entries: entries,
                actionsOf: (entry) =>
                    trackingActions(context, ref, tracker, entry, lists),
              ),
            ],
            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ],
      ),
    );
  }

  /// A title can be on several lists.
  static int _titles(TrackingLists lists) => {
    for (final entries in lists.values)
      for (final e in entries) e.mediaId,
  }.length;
}

/// Phones pull to refresh.
class _RefreshButton extends StatelessWidget {
  const _RefreshButton({required this.busy, required this.onPress});

  final bool busy;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) => FTooltip(
    tipBuilder: (_, _) => Text('tracking.refresh'.i18n),
    child: FButton.icon(
      variant: .ghost,
      size: .sm,
      semanticsLabel: 'tracking.refresh'.i18n,
      onPress: busy ? null : onPress,
      child: busy
          ? const FCircularProgress()
          : const Icon(FLucideIcons.refreshCw),
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(_gutter, 16, _gutter, 12),
    child: Semantics(
      header: true,
      child: Text.rich(
        TextSpan(
          text: label,
          children: [
            TextSpan(
              text: '  $count',
              style: TextStyle(
                fontWeight: FontWeight.w400,
                color: context.theme.colors.mutedForeground,
              ),
            ),
          ],
        ),
        style: context.theme.typography.body.sm.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}

/// One list, on the History grid's measures.
class _Covers extends StatelessWidget {
  const _Covers({required this.entries, required this.actionsOf});

  final List<DomainTrackingEntry> entries;
  final List<ContextMenuAction> Function(DomainTrackingEntry) actionsOf;

  static const _gap = 16.0;
  static const _minTile = 168.0;

  @override
  Widget build(BuildContext context) {
    // A tracker that doesn't count leaves no empty line under its titles.
    final counted = entries.any((e) => e.progress != null);
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(_gutter, 0, _gutter, 12),
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.crossAxisExtent;
          final columns = math.max(
            2,
            ((width + _gap) / (_minTile + _gap)).floor(),
          );
          final tile = (width - _gap * (columns - 1)) / columns;
          return SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: _gap,
              mainAxisSpacing: 24,
              mainAxisExtent:
                  tile * 1.5 +
                  DesktopTrackingTile.textHeight(context, counted: counted),
            ),
            itemCount: entries.length,
            itemBuilder: (context, i) => DesktopTrackingTile(
              key: ValueKey(entries[i].mediaId),
              entry: entries[i],
              onOpen: () => findTrackedTitle(context, entries[i]),
              actions: () => actionsOf(entries[i]),
            ),
          );
        },
      ),
    );
  }
}
