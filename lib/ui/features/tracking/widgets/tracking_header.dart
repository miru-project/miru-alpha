import 'dart:ui';

import 'package:extended_image/extended_image.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/data/services/trackers/tracker.dart';
import 'package:miru_alpha/domain/models/tracking.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/download/widget/app_chip_rail.dart';
import 'package:miru_alpha/ui/features/search/widget/search_filter_controls.dart';
import 'package:miru_alpha/ui/features/tracking/view_models/tracking_view_model.dart';
import 'package:miru_alpha/ui/features/tracking/widgets/tracking_labels.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/http/request.dart';

/// The tracker on screen, small: it is picked once, the lists are what the
/// page is for. The account and signing out are in the sheet it opens.
class TrackerSelector extends StatelessWidget {
  const TrackerSelector({
    super.key,
    required this.trackers,
    required this.selected,
    required this.account,
    required this.onChanged,
    required this.onLogout,
  });

  final List<Tracker> trackers;
  final Tracker selected;

  /// Null while signed out or unknown.
  final DomainTrackingAccount? account;
  final ValueChanged<Tracker> onChanged;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    // Shares a fixed-height bar with the title.
    maxScaleFactor: 1.3,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 160),
      child: FButton(
        variant: .outline,
        mainAxisSize: .min,
        semanticsLabel: '${'tracking.pick'.i18n}, ${selected.name}',
        prefix: account?.avatar == null
            ? selected.logo(size: 16, color: context.theme.colors.foreground)
            : _Avatar(tracker: selected, account: account!, size: 24),
        suffix: Icon(
          FLucideIcons.chevronsUpDown,
          size: 16,
          color: context.theme.colors.mutedForeground,
        ),
        onPress: () async {
          final theme = context.theme;
          var picked = selected;
          final logout = await showFSheet<bool>(
            context: context,
            side: .btt,
            useRootNavigator: true,
            // As tall as its content: large text needs more than the stock
            // 9/16.
            mainAxisMaxRatio: null,
            builder: (context) => FTheme(
              data: theme,
              child: _TrackerSheet(
                trackers: trackers,
                selected: selected,
                account: account,
                onTurned: (tracker) => picked = tracker,
              ),
            ),
          );
          if (logout ?? false) {
            onLogout();
          } else if (picked.id != selected.id) {
            onChanged(picked);
          }
        },
        child: Flexible(
          child: Text(
            selected.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    ),
  );
}

/// The user's picture; the tracker's logo without one, or until it loads.
class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.tracker,
    required this.account,
    required this.size,
  });

  final Tracker tracker;
  final DomainTrackingAccount account;
  final double size;

  @override
  Widget build(BuildContext context) {
    final logo = tracker.logo(
      size: size * .5,
      color: context.theme.colors.foreground,
    );
    final url = account.avatar;
    return url == null
        ? FAvatar.raw(size: size, child: logo)
        : FAvatar(
            size: size,
            image: ExtendedNetworkImageProvider(
              MiruRequest.proxyUrl(url).toString(),
              retries: 1,
            ),
            fallback: logo,
          );
  }
}

/// The sheet's heading: what it picks, who is signed in to the tracker on
/// screen, and the way out.
class _SheetTitle extends StatelessWidget {
  const _SheetTitle({required this.tracker, required this.account});

  final Tracker tracker;
  final DomainTrackingAccount? account;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final body = context.theme.typography.body;
    return Row(
      children: [
        if (account case final account?) ...[
          _Avatar(tracker: tracker, account: account, size: 44),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'tracking.pick'.i18n,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: body.xl.copyWith(
                    color: colors.foreground,
                    fontWeight: FontWeight.w700,
                    // The scale's own leading pulls the two lines apart.
                    height: 1.2,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                account == null
                    ? 'tracking.pick_hint'.i18n
                    : 'tracking.signed_in'.i18n.fill({
                        'user': account!.name,
                        'provider': tracker.name,
                      }),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: body.sm.copyWith(
                  color: colors.mutedForeground,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
        if (account != null)
          Transform.translate(
            // The glyph ends on the sheet's edge, not the button's box.
            offset: const Offset(12, 0),
            child: FButton.icon(
              variant: .ghost,
              semanticsLabel: 'tracking.logout'.i18n,
              onPress: () => Navigator.of(context).pop(true),
              child: Icon(FLucideIcons.logOut, color: colors.mutedForeground),
            ),
          ),
      ],
    );
  }
}

/// Where the wheel rests when the sheet closes is the pick; passing a tracker
/// loads nothing. Tapping a row turns to it and closes.
class _TrackerSheet extends HookWidget {
  const _TrackerSheet({
    required this.trackers,
    required this.selected,
    required this.account,
    required this.onTurned,
  });

  final List<Tracker> trackers;
  final Tracker selected;
  final DomainTrackingAccount? account;
  final ValueChanged<Tracker> onTurned;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final controller = useMemoized(
      () => FPickerController(
        indexes: [trackers.indexWhere((t) => t.id == selected.id)],
      ),
    );
    useEffect(() => controller.dispose, [controller]);
    final animate = !MediaQuery.disableAnimationsOf(context);

    Future<void> pick(int i) async {
      onTurned(trackers[i]);
      if (animate) await controller.animateTo([i]);
      if (context.mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
        Navigator.of(context).pop();
      }
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SheetTitle(tracker: selected, account: account),
                  const SizedBox(height: 12),
                  SizedBox(
                    // The picked row and one either side.
                    height: 156,
                    child: ScrollConfiguration(
                      // Flutter leaves the mouse out: it couldn't drag.
                      behavior: ScrollConfiguration.of(
                        context,
                      ).copyWith(dragDevices: PointerDeviceKind.values.toSet()),
                      child: FPicker(
                        // Stock hugs the text line; 44 rows as touch targets.
                        style: const .delta(selectionHeightAdjustment: 16),
                        control: .managed(
                          controller: controller,
                          onChange: (value) => onTurned(trackers[value.first]),
                        ),
                        children: [
                          FPickerWheel(
                            itemExtent: 44,
                            children: [
                              for (final (i, tracker) in trackers.indexed)
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => pick(i),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    spacing: 8,
                                    children: [
                                      tracker.logo(
                                        size: 18,
                                        color: colors.foreground,
                                      ),
                                      Flexible(
                                        child: Text(
                                          tracker.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Media kind (always one), then the lists with their counts (tap again to
/// clear). One list narrows nothing, so it gets no pill.
class TrackingFilterRail extends StatelessWidget {
  const TrackingFilterRail({
    super.key,
    required this.filter,
    required this.counts,
    required this.onMedia,
    required this.onList,
  });

  final TrackingFilter filter;
  final Map<TrackingList, int> counts;
  final ValueChanged<TrackingMedia> onMedia;
  final ValueChanged<TrackingList> onList;

  @override
  Widget build(BuildContext context) => AppChipRail(
    children: [
      for (final media in filter.tracker.media)
        _pill(
          media,
          label: trackingMediaLabel(media),
          selected: media == filter.media,
          onTap: () => onMedia(media),
        ),
      if (counts.length > 1 || filter.list != null) ...[
        Center(
          child: Container(
            width: 1,
            height: 20,
            color: context.theme.colors.border,
          ),
        ),
        for (final MapEntry(key: list, value: count) in counts.entries)
          _pill(
            list,
            label: trackingListLabel(list, filter.media),
            count: count,
            selected: list == filter.list,
            onTap: () => onList(list),
          ),
      ],
    ],
  );

  Widget _pill(
    Object key, {
    required String label,
    int? count,
    required bool selected,
    required VoidCallback onTap,
  }) => Semantics(
    key: ValueKey(key),
    selected: selected,
    child: Center(
      widthFactor: 1,
      child: SearchPill(
        label: label,
        count: count,
        selected: selected,
        onTap: onTap,
      ),
    ),
  );
}

/// The tabs' big heading; back only when the page was pushed (desktop has it
/// in the sidebar).
class TrackingTitleBar extends StatelessWidget {
  const TrackingTitleBar({
    super.key,
    required this.gutter,
    this.actions = const [],
  });

  static const extent = 56.0;

  final double gutter;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final back = Navigator.of(context).canPop();
    return ColoredBox(
      color: context.theme.colors.background,
      // Slides up whole as the sliver shrinks, instead of being squashed.
      child: OverflowBox(
        alignment: Alignment.bottomCenter,
        minHeight: extent,
        maxHeight: extent,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            back ? gutter - (kPageGutter - kPageBackGutter) : gutter,
            2,
            gutter,
            10,
          ),
          child: Row(
            children: [
              if (back) ...[const HeaderBack(), const SizedBox(width: 4)],
              Expanded(
                child: SnapSheetHeader(
                  title: 'tracking.title'.i18n,
                  padding: EdgeInsets.zero,
                  suffix: actions,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
