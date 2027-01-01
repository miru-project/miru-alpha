import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/domain/models/tracking.dart';
import 'package:miru_alpha/provider/tracking/tracker_provider.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/core/widget/context_menu.dart';
import 'package:miru_alpha/ui/features/download/widget/app_chip_rail.dart';
import 'package:miru_alpha/ui/features/search/widget/search_field.dart';
import 'package:miru_alpha/ui/features/search/widget/search_page_header.dart';
import 'package:miru_alpha/ui/features/tracking/view_models/tracking_view_model.dart';
import 'package:miru_alpha/ui/features/tracking/widgets/tracking_actions.dart';
import 'package:miru_alpha/ui/features/tracking/widgets/tracking_header.dart';
import 'package:miru_alpha/ui/features/tracking/widgets/tracking_labels.dart';
import 'package:miru_alpha/ui/features/tracking/widgets/tracking_states.dart';
import 'package:miru_alpha/ui/features/tracking/widgets/tracking_tile.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// The user's own lists on each tracker. The selector switches between them;
/// each one signs in, loads and fails on its own.
class TrackingMobileView extends HookConsumerWidget {
  const TrackingMobileView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(trackingBrowseProvider);
    final notifier = ref.read(trackingBrowseProvider.notifier);
    final tracker = filter.tracker;
    final user = ref.watch(trackerAccountProvider(tracker.id)).value;
    final searchController = useTextEditingController(text: filter.query);
    final scrollController = useScrollController();

    Future<void> reload() => reloadTracking(ref, filter);

    return MiruScaffold.mobile(
      childPad: false,
      scrollController: scrollController,
      onRefresh: reload,
      sliverHeaders: [
        SimpleSliverHeaderDelegate(
          maxExtent: TrackingTitleBar.extent,
          child: TrackingTitleBar(
            gutter: kPageGutter,
            actions: [
              TrackerSelector(
                trackers: ref.watch(trackersProvider),
                selected: tracker,
                account: user,
                onChanged: (next) {
                  searchController.clear();
                  notifier.setTracker(next);
                },
                onLogout: () => confirmTrackerLogout(context, ref, tracker),
              ),
            ],
          ),
        ),
      ],
      slivers: [
        if (user != null)
          ..._library(
            context,
            ref,
            filter,
            searchController,
            scrollController,
            reload,
          ),
        if (user == null) TrackingSignedOut(filter: filter),
      ],
    );
  }

  List<Widget> _library(
    BuildContext context,
    WidgetRef ref,
    TrackingFilter filter,
    TextEditingController searchController,
    ScrollController scrollController,
    VoidCallback reload,
  ) {
    final notifier = ref.read(trackingBrowseProvider.notifier);
    final library = ref.watch(
      trackerLibraryProvider(filter.tracker.id, filter.media),
    );
    final lists = library.value;
    final result = browseTracking(
      lists ?? const {},
      list: filter.list,
      query: filter.query,
    );
    final standIn = trackingStandIn(
      filter: filter,
      library: library,
      result: result,
      onRetry: reload,
      onClear: () {
        searchController.clear();
        notifier.clear();
      },
    );
    final listed = result.counts.isNotEmpty;
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    // New results start at the top, under the pinned controls.
    ValueChanged<T> narrow<T>(ValueChanged<T> change) => (value) {
      change(value);
      if (scrollController.hasClients &&
          scrollController.offset > TrackingTitleBar.extent) {
        scrollController.jumpTo(TrackingTitleBar.extent);
      }
    };

    return [
      SliverPersistentHeader(
        pinned: true,
        delegate: searchHeaderSliver(
          context,
          extent: (listed ? 48 * scale + 4 : 0) + kAppChipRailHeight + 9,
          child: Padding(
            // Outside the hairline: it ends on the page gutter.
            padding: EdgeInsets.symmetric(horizontal: kPageGutter),
            child: Container(
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: context.theme.colors.border,
                    width: 0.5,
                  ),
                ),
              ),
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (listed) ...[
                    Expanded(
                      child: Center(
                        child: searchField(
                          controller: searchController,
                          hint: 'tracking.search_hint'.i18n,
                          onChange: narrow(notifier.setQuery),
                          onSubmit: notifier.setQuery,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                  TrackingFilterRail(
                    filter: filter,
                    counts: result.counts,
                    onMedia: narrow(notifier.setMedia),
                    onList: narrow(notifier.toggleList),
                  ),
                ],
              ),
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
            child: _SectionHeader(
              label: trackingListLabel(list, filter.media),
              count: entries.length,
            ),
          ),
          _SectionGrid(
            entries: entries,
            actionsOf: (entry) => trackingActions(
              context,
              ref,
              filter.tracker,
              entry,
              lists ?? const {},
            ),
          ),
        ],
        // Last row clears the nav bar.
        const SliverToBoxAdapter(child: SizedBox(height: 96)),
      ],
    ];
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final style = context.theme.typography.body.xs.copyWith(
      color: context.theme.colors.mutedForeground,
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(kPageGutter, 16, kPageGutter, 8),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                label,
                style: style.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ),
          Text('$count', style: style),
        ],
      ),
    );
  }
}

/// One list as covers: 3 across on a phone, more when wider.
class _SectionGrid extends StatelessWidget {
  const _SectionGrid({required this.entries, required this.actionsOf});

  static const _spacing = 12.0;
  static const _maxCover = 140.0;

  final List<DomainTrackingEntry> entries;
  final List<ContextMenuAction> Function(DomainTrackingEntry) actionsOf;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      final room = constraints.crossAxisExtent - kPageGutter * 2;
      final columns = ((room + _spacing) / (_maxCover + _spacing)).ceil();
      final width = (room - _spacing * (columns - 1)) / columns;
      return SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: kPageGutter),
        sliver: SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: _spacing,
            mainAxisSpacing: 16,
            mainAxisExtent: TrackingTile.extentFor(context, width),
          ),
          itemCount: entries.length,
          itemBuilder: (context, i) => TrackingTile(
            key: ValueKey(entries[i].mediaId),
            entry: entries[i],
            width: width,
            onOpen: () => findTrackedTitle(context, entries[i]),
            actions: () => actionsOf(entries[i]),
          ),
        ),
      );
    },
  );
}
