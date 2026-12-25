import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/data/services/trackers/tracker.dart';
import 'package:miru_alpha/domain/models/tracking.dart';
import 'package:miru_alpha/provider/tracking/tracker_provider.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/core/loading_state.dart';
import 'package:miru_alpha/ui/core/widget/context_menu.dart';
import 'package:miru_alpha/ui/features/download/widget/app_chip_rail.dart';
import 'package:miru_alpha/ui/features/search/widget/search_field.dart';
import 'package:miru_alpha/ui/features/search/widget/search_page_header.dart';
import 'package:miru_alpha/ui/features/tracking/view_models/tracking_view_model.dart';
import 'package:miru_alpha/ui/features/tracking/widgets/tracking_header.dart';
import 'package:miru_alpha/ui/features/tracking/widgets/tracking_labels.dart';
import 'package:miru_alpha/ui/features/tracking/widgets/tracking_tile.dart';
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

/// The user's own lists on each [Tracker]. The selector switches between them;
/// each one signs in, loads and fails on its own.
class TrackingView extends HookConsumerWidget {
  const TrackingView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A key added in Settings unlocks its sign-in.
    useListenable(MiruSettings.revision);
    final filter = ref.watch(trackingBrowseProvider);
    final notifier = ref.read(trackingBrowseProvider.notifier);
    final tracker = filter.tracker;
    final account = ref.watch(trackerAccountProvider(tracker.id));
    final user = account.value;
    final mobile = DeviceUtil.isMobileLayout(context);
    final gutter = mobile ? kPageGutter : 20.0;
    final searchController = useTextEditingController(text: filter.query);
    final scrollController = useScrollController();

    Future<void> reload() async {
      if (user == null) {
        await _reloadAccount(ref, tracker);
        return;
      }
      await ref
          .read(trackerLibraryProvider(tracker.id, filter.media).notifier)
          .reload();
    }

    return MiruScaffold.mobile(
      childPad: false,
      scrollController: scrollController,
      onRefresh: reload,
      sliverHeaders: [
        SimpleSliverHeaderDelegate(
          maxExtent: TrackingTitleBar.extent,
          child: TrackingTitleBar(
            gutter: gutter,
            actions: [
              // Phones pull to refresh.
              if (!mobile)
                FButton.icon(
                  variant: .ghost,
                  semanticsLabel: 'tracking.sync_all'.i18n,
                  onPress: reload,
                  child: Icon(
                    FLucideIcons.refreshCw,
                    color: context.theme.colors.mutedForeground,
                  ),
                ),
              TrackerSelector(
                trackers: ref.watch(trackersProvider),
                selected: tracker,
                account: user,
                onChanged: (next) {
                  searchController.clear();
                  notifier.setTracker(next);
                },
                onLogout: () => _confirmLogout(context, ref, tracker),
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
            gutter,
            reload,
          ),
        if (user == null) _signedOut(context, ref, tracker, account),
      ],
    );
  }

  List<Widget> _library(
    BuildContext context,
    WidgetRef ref,
    TrackingFilter filter,
    TextEditingController searchController,
    ScrollController scrollController,
    double gutter,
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
            padding: EdgeInsets.symmetric(horizontal: gutter),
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
      if (lists == null && library.hasError)
        TrackingBlock(
          icon: FLucideIcons.cloudOff,
          title: 'tracking.load_failed'.i18n,
          hint: 'tracking.load_failed_hint'.i18n,
          action: 'common.retry'.i18n,
          onAction: reload,
        )
      else if (lists == null)
        const SliverFillRemaining(child: LoadingState())
      else if (!listed)
        TrackingBlock(
          icon: FLucideIcons.clipboardClock,
          title: 'tracking.empty'.i18n,
          hint: 'tracking.empty_hint'.i18n.fill({
            'provider': filter.tracker.name,
          }),
        )
      else if (result.sections.isEmpty)
        TrackingBlock(
          icon: FLucideIcons.searchX,
          title: 'common.no_results'.i18n,
          action: 'favorite.clear_filters'.i18n,
          onAction: () {
            searchController.clear();
            notifier.clear();
          },
        )
      else ...[
        for (final MapEntry(key: list, value: entries)
            in result.sections.entries) ...[
          SliverToBoxAdapter(
            child: _SectionHeader(
              label: trackingListLabel(list, filter.media),
              count: entries.length,
              gutter: gutter,
            ),
          ),
          _SectionGrid(
            entries: entries,
            gutter: gutter,
            actionsOf: (entry) =>
                _actions(context, ref, filter.tracker, entry, lists),
          ),
        ],
        // Last row clears the nav bar.
        const SliverToBoxAdapter(child: SizedBox(height: 96)),
      ],
    ];
  }
}

Future<void> _reloadAccount(WidgetRef ref, Tracker tracker) async {
  try {
    await ref.read(trackerAccountProvider(tracker.id).notifier).reload();
  } catch (_) {
    // Shown by the page.
  }
}

/// No account to show: still asking, couldn't ask, no key, waiting for the
/// browser, or simply not signed in.
Widget _signedOut(
  BuildContext context,
  WidgetRef ref,
  Tracker tracker,
  AsyncValue<DomainTrackingAccount?> account,
) {
  final login = ref.read(trackingLoginProvider.notifier);
  final name = {'provider': tracker.name};
  if (ref.watch(trackingLoginProvider) == tracker.id) {
    return TrackingBlock(
      title: 'tracking.waiting'.i18n.fill(name),
      hint: 'tracking.waiting_hint'.i18n,
      action: 'tracking.open_again'.i18n,
      onAction: () => login.start(tracker),
      secondary: 'common.cancel'.i18n,
      onSecondary: login.cancel,
    );
  }
  if (account.isLoading) {
    return const SliverFillRemaining(child: LoadingState());
  }
  if (account.hasError) {
    return TrackingBlock(
      icon: FLucideIcons.cloudOff,
      title: 'tracking.load_failed'.i18n,
      hint: 'tracking.load_failed_hint'.i18n,
      action: 'common.retry'.i18n,
      onAction: () => _reloadAccount(ref, tracker),
    );
  }
  if (!tracker.ready) {
    return TrackingBlock(
      icon: FLucideIcons.keyRound,
      title: 'tracking.key_title'.i18n.fill(name),
      hint: 'tracking.key_hint'.i18n,
      action: 'tracking.key_action'.i18n,
      onAction: () => context.push('/settings/general'),
    );
  }
  return TrackingBlock(
    icon: FLucideIcons.clipboardClock,
    title: 'tracking.connect_title'.i18n.fill(name),
    hint: 'tracking.connect_hint'.i18n.fill(name),
    action: 'tracking.login_to'.i18n.fill(name),
    onAction: () => login.start(tracker),
  );
}

void _confirmLogout(BuildContext context, WidgetRef ref, Tracker tracker) {
  final name = {'provider': tracker.name};
  showMiruDialog(
    context: context,
    title: Text('tracking.logout_title'.i18n.fill(name)),
    body: Text('tracking.logout_hint'.i18n.fill(name)),
    actions: [
      FButton(
        variant: .ghost,
        onPress: () => Navigator.of(context, rootNavigator: true).pop(),
        child: Text('common.cancel'.i18n),
      ),
      FButton(
        onPress: () async {
          Navigator.of(context, rootNavigator: true).pop();
          try {
            await ref
                .read(trackerAccountProvider(tracker.id).notifier)
                .logout();
          } catch (_) {
            showSimpleToast('tracking.logout_failed'.i18n, 3);
          }
        },
        child: Text('tracking.logout'.i18n),
      ),
    ],
  );
}

/// The app's search, seeded with the title. Desktop has no input page.
void _find(BuildContext context, DomainTrackingEntry entry) => context.push(
  DeviceUtil.isMobileLayout(context) ? '/search/input' : '/search',
  extra: entry.title,
);

const _listIcons = {
  TrackingList.watchlist: FLucideIcons.bookmark,
  TrackingList.favorite: FLucideIcons.heart,
  TrackingList.rated: FLucideIcons.star,
};

List<ContextMenuAction> _actions(
  BuildContext context,
  WidgetRef ref,
  Tracker tracker,
  DomainTrackingEntry entry,
  TrackingLists lists,
) {
  // The list's own copy: a rating's carries the score, which undo needs.
  DomainTrackingEntry? on(TrackingList list) =>
      lists[list]?.where((e) => e.mediaId == entry.mediaId).firstOrNull;
  return [
    ContextMenuAction(
      label: 'tracking.find'.i18n,
      icon: FLucideIcons.search,
      onPress: () => _find(context, entry),
    ),
    if (tracker.canEdit)
      ContextMenuAction(
        label: 'tracking.edit'.i18n,
        icon: FLucideIcons.pencil,
        onPress: () => _edit(context, ref, tracker, entry),
      ),
    ContextMenuAction(
      label: 'tracking.open_on'.i18n.fill({'provider': tracker.name}),
      icon: FLucideIcons.externalLink,
      onPress: () async {
        try {
          await ref.read(trackingBrowserProvider)(tracker.webPage(entry));
        } catch (_) {
          showSimpleToast('common.error'.i18n);
        }
      },
    ),
    for (final list in tracker.editableLists)
      // A rating can be taken back here, not given: it needs a score.
      if (on(list) != null || list != TrackingList.rated)
        ContextMenuAction(
          label: (on(list) == null ? 'tracking.add_to' : 'tracking.remove_from')
              .i18n
              .fill({'list': trackingListLabel(list, entry.media)}),
          icon: _listIcons[list] ?? FLucideIcons.list,
          onPress: () => _setOnList(
            ref,
            tracker,
            on(list) ?? entry,
            list,
            on: on(list) == null,
          ),
        ),
  ];
}

Future<void> _edit(
  BuildContext context,
  WidgetRef ref,
  Tracker tracker,
  DomainTrackingEntry entry,
) async {
  final changed = await tracker.edit(context, entry);
  if (!changed || !context.mounted) return;
  await ref
      .read(trackerLibraryProvider(tracker.id, entry.media).notifier)
      .reload();
}

Future<void> _setOnList(
  WidgetRef ref,
  Tracker tracker,
  DomainTrackingEntry entry,
  TrackingList list, {
  required bool on,
}) async {
  final library = ref.read(
    trackerLibraryProvider(tracker.id, entry.media).notifier,
  );
  Future<bool> change(bool on) async {
    final ok = await library.setOnList(entry, list, on: on);
    if (!ok) showSimpleToast('tracking.change_failed'.i18n, 3);
    return ok;
  }

  if (!await change(on)) return;
  final label = {'list': trackingListLabel(list, entry.media)};
  if (on) {
    showSimpleToast('tracking.added_to'.i18n.fill(label));
  } else {
    showUndoToast(
      title: 'tracking.removed_from'.i18n.fill(label),
      icon: FLucideIcons.trash2,
      onUndo: () => change(true),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.label,
    required this.count,
    required this.gutter,
  });

  final String label;
  final int count;
  final double gutter;

  @override
  Widget build(BuildContext context) {
    final style = context.theme.typography.body.xs.copyWith(
      color: context.theme.colors.mutedForeground,
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(gutter, 16, gutter, 8),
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
  const _SectionGrid({
    required this.entries,
    required this.gutter,
    required this.actionsOf,
  });

  static const _spacing = 12.0;
  static const _maxCover = 140.0;

  final List<DomainTrackingEntry> entries;
  final double gutter;
  final List<ContextMenuAction> Function(DomainTrackingEntry) actionsOf;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      final room = constraints.crossAxisExtent - gutter * 2;
      final columns = ((room + _spacing) / (_maxCover + _spacing)).ceil();
      final width = (room - _spacing * (columns - 1)) / columns;
      return SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: gutter),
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
            onOpen: () => _find(context, entries[i]),
            actions: () => actionsOf(entries[i]),
          ),
        ),
      );
    },
  );
}
