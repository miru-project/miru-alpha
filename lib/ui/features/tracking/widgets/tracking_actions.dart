import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/data/services/trackers/tracker.dart';
import 'package:miru_alpha/domain/models/tracking.dart';
import 'package:miru_alpha/provider/tracking/tracker_provider.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/core/widget/context_menu.dart';
import 'package:miru_alpha/ui/features/tracking/view_models/tracking_view_model.dart';
import 'package:miru_alpha/ui/features/tracking/widgets/tracking_labels.dart';
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Asks again for what the page shows: the account while there is none, else
/// the lists. What is shown stays until the answer.
Future<void> reloadTracking(WidgetRef ref, TrackingFilter filter) async {
  final account = trackerAccountProvider(filter.tracker.id);
  if (ref.read(account).value == null) {
    try {
      await ref.read(account.notifier).reload();
    } catch (_) {
      // Shown by the page.
    }
    return;
  }
  final library = trackerLibraryProvider(filter.tracker.id, filter.media);
  await ref.read(library.notifier).reload();
  if (!ref.context.mounted) return;
  final now = ref.read(library);
  // Without lists the page itself says so.
  if (now.hasError && now.value != null) {
    showSimpleToast('tracking.refresh_failed'.i18n, 3);
  }
}

Future<void> confirmTrackerLogout(
  BuildContext context,
  WidgetRef ref,
  Tracker tracker,
) async {
  final name = {'provider': tracker.name};
  final confirmed = await showMiruDialog<bool>(
    context: context,
    title: Text('tracking.logout_title'.i18n.fill(name)),
    body: Text('tracking.logout_hint'.i18n.fill(name)),
    actions: [
      FButton(
        variant: .ghost,
        onPress: () => Navigator.of(context).pop(),
        child: Text('common.cancel'.i18n),
      ),
      FButton(
        onPress: () => Navigator.of(context).pop(true),
        child: Text('tracking.logout'.i18n),
      ),
    ],
  );
  if (confirmed != true || !context.mounted) return;
  try {
    await ref.read(trackerAccountProvider(tracker.id).notifier).logout();
  } catch (_) {
    showSimpleToast('tracking.logout_failed'.i18n, 3);
  }
}

/// The app's search, seeded with the title. Desktop has no input page.
void findTrackedTitle(BuildContext context, DomainTrackingEntry entry) =>
    context.push(
      DeviceUtil.isMobileLayout(context) ? '/search/input' : '/search',
      extra: entry.title,
    );

const _listIcons = {
  TrackingList.watchlist: FLucideIcons.bookmark,
  TrackingList.favorite: FLucideIcons.heart,
  TrackingList.rated: FLucideIcons.star,
};

/// The title's menu, on the phone and on desktop.
List<ContextMenuAction> trackingActions(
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
      onPress: () => findTrackedTitle(context, entry),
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
