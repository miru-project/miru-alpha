import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/ui/core/amination/flip_slide.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/ui/core/widget/miru_segmented_control.dart';
import 'package:miru_alpha/ui/features/favorite/widget/favorite_delete_zone.dart';
import 'package:miru_alpha/ui/features/favorite/widget/favorite_draggable_chip.dart';
import 'package:miru_alpha/ui/features/favorite/widget/favorite_tag_chip.dart';
import 'package:miru_alpha/ui/features/home/widget/dashboard/home_section_header.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Opens the group manager as a low-height bottom sheet.
///
/// Every edit commits straight to [favoritePageProvider], so the feed behind
/// the sheet updates live while it is open — there is no Apply/Done step; a
/// barrier tap, back gesture or drag dismisses. The barrier is tinted lighter
/// than forui's default so the live update stays readable behind it
/// (real-time preview, top half of the screen visible).
///
/// [manageOnly]: opened away from the Favorites page, where filtering it would
/// go unseen: chips can be moved and deleted, not picked.
Future<void> showFavoriteGroupSheet(
  BuildContext context, {
  bool manageOnly = false,
}) {
  return showFSheet<void>(
    context: context,
    side: .btt,
    style: .delta(
      barrierFilter: (context, animation) => ColorFilter.mode(
        Color.lerp(
          const Color(0x00000000),
          context.theme.colors.barrier.withValues(alpha: 0.25),
          animation,
        )!,
        .srcOver,
      ),
    ),
    builder: (context) => FavoriteGroupSheet(manageOnly: manageOnly),
  );
}

/// Group manager: tap a chip to filter, hold + drag to reorder (others
/// slide aside live, the list auto-scrolls at its edges) or onto the red
/// zone that appears above the sheet to delete (undo toast). Releasing
/// snaps the chip into its gap; off the list the order springs back.
/// Header Edit is the tap-only twin (U-49): × on each chip; system back
/// leaves it before closing the sheet. Screen readers get move / delete as
/// custom actions.
class FavoriteGroupSheet extends HookConsumerWidget {
  const FavoriteGroupSheet({super.key, this.manageOnly = false});

  final bool manageOnly;

  /// The sheet must not pass mid-screen: the feed above stays visible for
  /// the live preview, and the delete zone needs the room above it.
  static const _maxSheetRatio = 0.45;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = ref.watch(
      favoritePageProvider.select((e) => e.favoriteGroups),
    );
    final selected = ref.watch(
      favoritePageProvider.select((e) => e.selectedFavoriteGroups),
    );
    final filterMode = ref.watch(
      favoritePageProvider.select((e) => e.filterMode),
    );
    final notifier = ref.read(favoritePageProvider.notifier);
    final typography = context.theme.typography;
    final colors = context.theme.colors;

    final textController = useTextEditingController();
    final editing = useState(manageOnly);
    // Drag mode: the dragged key + the live order while the finger is down.
    final dragging = useState<String?>(null);
    final order = useState<List<String>?>(null);
    // Last released chip + where, so it slides home from the finger.
    final settle = useState<({String key, Offset from})?>(null);
    final zone = useMemoized(OverlayPortalController.new);
    final zoneBottom = useState(0.0);
    final sheetKey = useMemoized(GlobalKey.new);
    final viewportKey = useMemoized(GlobalKey.new);
    final contentKey = useMemoized(GlobalKey.new);
    final chipKeys = useMemoized(() => <String, GlobalKey>{});
    final autoScroller = useRef<EdgeDraggingAutoScroller?>(null);
    // Chips present on open don't pop in; ones added later do.
    final initialKeys = useMemoized(
      () => {for (final g in groups) favoriteGroupKey(g.name)},
    );

    final byKey = {for (final g in groups) favoriteGroupKey(g.name): g};
    final keys = order.value ?? [...byKey.keys];
    final shown = [
      for (final k in keys)
        if (byKey[k] != null) byKey[k]!,
    ];
    final selectedKeys = {for (final g in selected) favoriteGroupKey(g.name)};

    // Live validation: a taken name (case-insensitive) is flagged while
    // typing, before Add is pressed.
    final draft = useValueListenable(textController).text.trim();
    final nameTaken =
        draft.isNotEmpty && byKey.containsKey(favoriteGroupKey(draft));
    final saving = useState(false);
    final canAdd = draft.isNotEmpty && !nameTaken && !saving.value;

    // Persisted (DB, then provider): the new chip survives refresh/restart.
    Future<void> addGroup() async {
      if (!canAdd) return;
      saving.value = true;
      final result = await notifier.createFavoriteGroup(draft);
      if (!context.mounted) return;
      saving.value = false;
      switch (result) {
        case FavoriteGroupCreate.created:
          textController.clear();
        case FavoriteGroupCreate.failed:
          showSimpleToast('favorite.add_group_failed'.i18n);
        case FavoriteGroupCreate.empty || FavoriteGroupCreate.exists:
          break; // inline message / disabled button already say why
      }
    }

    void delete(FavoriteGroup group) {
      notifier.deleteGroupDeferred(group);
      HapticFeedback.mediumImpact();
      showUndoToast(
        title: 'favorite.group_deleted'.i18n.fill({'name': group.name}),
        icon: FLucideIcons.trash2,
        duration: kFavoriteGroupUndoWindow,
        onUndo: () => notifier.undoGroupDelete(group.name),
      );
    }

    void move(String key, int delta) {
      final next = [...byKey.keys];
      final from = next.indexOf(key);
      final to = (from + delta).clamp(0, next.length - 1);
      if (from < 0 || from == to) return;
      next.insert(to, next.removeAt(from));
      notifier.reorderGroups(next);
    }

    void startDrag(String key) {
      settle.value = null;
      dragging.value = key;
      order.value = [...byKey.keys];
      // Zone sits just above the sheet's top edge, in Overlay space.
      final overlayBox =
          Overlay.of(context).context.findRenderObject() as RenderBox?;
      final sheetBox =
          sheetKey.currentContext?.findRenderObject() as RenderBox?;
      if (overlayBox != null && sheetBox != null) {
        final top = sheetBox.localToGlobal(Offset.zero, ancestor: overlayBox);
        zoneBottom.value = overlayBox.size.height - top.dy;
      }
      zone.show();
      final scrollContext = contentKey.currentContext;
      if (scrollContext != null) {
        autoScroller.value = EdgeDraggingAutoScroller(
          Scrollable.of(scrollContext),
          velocityScalar: 40,
        );
      }
    }

    /// Settled (layout) rect of a chip: its [FlipSlide] root, whose own
    /// slide transform is excluded — decisions never chase an animation.
    Rect? layoutRect(String key) {
      final box =
          chipKeys[key]?.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) return null;
      return box.localToGlobal(Offset.zero) & box.size;
    }

    /// Chip the finger points at: the one under it, else the nearest in its
    /// row, else the list's near end — empty space snaps too. Null over the
    /// dragged chip's own gap.
    String? targetAt(Offset p, String dragged) {
      if (layoutRect(dragged)?.contains(p) ?? false) return null;
      final others = [
        for (final k in order.value ?? const <String>[])
          if (k != dragged)
            if (layoutRect(k) case final rect?) (key: k, rect: rect),
      ];
      if (others.isEmpty) return null;
      double gap(Rect r) => math.max(r.left - p.dx, p.dx - r.right);
      final row = [
        for (final o in others)
          if (p.dy >= o.rect.top - kFavoriteChipGap / 2 &&
              p.dy <= o.rect.bottom + kFavoriteChipGap / 2)
            o,
      ];
      if (row.isNotEmpty) {
        return row.reduce((a, b) => gap(b.rect) < gap(a.rect) ? b : a).key;
      }
      return (p.dy < others.first.rect.top ? others.first : others.last).key;
    }

    /// Live reorder with hysteresis: moving forward the finger must be past
    /// the target's centre in reading order, backward before it. After a
    /// move the dragged chip sits on the far side, so the same position
    /// can't flip it back (no ping-pong between unequal widths / rows).
    void hover(String dragged, String target, Offset p) {
      final list = order.value;
      final r = layoutRect(target);
      if (list == null || r == null) return;
      final from = list.indexOf(dragged);
      final to = list.indexOf(target);
      if (from < 0 || to < 0) return;
      final after = p.dy > r.bottom || (p.dy >= r.top && p.dx > r.center.dx);
      final before = p.dy < r.top || (p.dy <= r.bottom && p.dx < r.center.dx);
      if (from < to ? !after : !before) return;
      // Forward lands after the target, backward before it.
      order.value = [...list]
        ..removeAt(from)
        ..insert(to, list[from]);
      HapticFeedback.selectionClick();
    }

    void updateDrag(Offset global) {
      final scroller = autoScroller.value;
      final viewport =
          viewportKey.currentContext?.findRenderObject() as RenderBox?;
      if (scroller == null || viewport == null) return;
      final rect = viewport.localToGlobal(Offset.zero) & viewport.size;
      // Only near the chip list: heading for the delete zone must not
      // scroll it.
      if (rect.inflate(24).contains(global)) {
        scroller.startAutoScrollIfNecessary(
          Rect.fromCenter(center: global, width: 8, height: 40),
        );
        final key = dragging.value;
        final target = key == null ? null : targetAt(global, key);
        if (target != null) hover(key!, target, global);
      } else {
        scroller.stopAutoScroll();
        // Off the list: a drop here (or a delete) keeps the saved order.
        if (!listEquals(order.value, [...byKey.keys])) {
          order.value = [...byKey.keys];
        }
      }
    }

    void endDrag(DraggableDetails details) {
      final key = dragging.value;
      final wrap = contentKey.currentContext?.findRenderObject() as RenderBox?;
      if (key != null && wrap != null && !details.wasAccepted) {
        settle.value = (key: key, from: wrap.globalToLocal(details.offset));
      }
      autoScroller.value?.stopAutoScroll();
      autoScroller.value = null;
      final next = order.value;
      if (next != null &&
          !listEquals(next, [
            for (final g in groups) favoriteGroupKey(g.name),
          ])) {
        // Deleted keys stay in the saved order so Undo restores in place.
        notifier.reorderGroups(next);
      }
      order.value = null;
      dragging.value = null;
      zone.hide();
    }

    final screenHeight = MediaQuery.sizeOf(context).height;
    // showFSheet hands the keyboard (or home indicator) to its builder as
    // bottom padding; the sheet must sit above it. Only the part that
    // reaches the sheet counts: shown inside the shell, the bottom nav
    // already sits between the sheet and the screen edge.
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final gapBelow = useState(0.0);
    void measureGap() {
      final box = sheetKey.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize || !context.mounted) return;
      // Bottom edge doesn't depend on our padding (bottom-aligned): stable.
      final bottom = box.localToGlobal(Offset(0, box.size.height)).dy;
      final gap = math.max(0.0, screenHeight - bottom);
      if ((gap - gapBelow.value).abs() > 0.5) gapBelow.value = gap;
    }

    // After each build (keyboard, rotation) …
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) => measureGap());
      return null;
    });
    // … and once the slide-in settles (mid-slide the sheet is off-screen).
    final route = ModalRoute.of(context);
    useEffect(() {
      final animation = route?.animation;
      if (animation == null) return null;
      void onStatus(AnimationStatus status) {
        if (status == AnimationStatus.completed) measureGap();
      }

      animation.addStatusListener(onStatus);
      return () => animation.removeStatusListener(onStatus);
    }, [route]);
    final insetOverSheet = math.max(0.0, bottomInset - gapBelow.value);
    // ≤ 45% of the screen, and ≤ 60% of what's left above the inset: with
    // the keyboard up the feed (live preview) keeps a strip and the chip
    // list shrinks + scrolls. (forui folds the keyboard into padding, so
    // one formula instead of detecting it.)
    final contentMax = math.min(
      screenHeight * _maxSheetRatio,
      (screenHeight - bottomInset - MediaQuery.paddingOf(context).top) * 0.6,
    );

    final inEdit = editing.value && groups.isNotEmpty;

    final sheet = OverlayPortal(
      controller: zone,
      overlayChildBuilder: (_) => Positioned(
        left: 16,
        right: 16,
        bottom: zoneBottom.value + 12,
        child: FavoriteDeleteZone(
          onDelete: (key) {
            final group = byKey[key];
            if (group != null) delete(group);
          },
        ),
      ),
      child: Container(
        key: sheetKey,
        decoration: BoxDecoration(
          color: colors.background,
          border: Border(top: BorderSide(color: colors.border)),
        ),
        // Background runs under the inset; content stops above it.
        padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + insetOverSheet),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: contentMax),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Signifier only: the whole sheet is the drag-to-dismiss area.
              SizedBox(
                height: 24,
                child: Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
              HomeSectionHeader(
                title: manageOnly
                    ? 'favorite.manage_tags'.i18n
                    : 'favorite.select_groups'.i18n,
                // In-place mode, no glyph (same as Quick Access).
                trailing: groups.isEmpty || manageOnly
                    ? null
                    : HomeSectionAction(
                        label: editing.value
                            ? 'common.done'.i18n
                            : 'common.edit'.i18n,
                        icon: null,
                        toggled: editing.value,
                        onPress: () => editing.value = !editing.value,
                      ),
              ),
              Text(
                manageOnly
                    ? 'favorite.manage_hint'.i18n
                    : 'favorite.groups_hint'.i18n,
                style: typography.body.xs2.copyWith(
                  color: colors.mutedForeground,
                ),
              ),
              const SizedBox(height: 12),
              // Match mode belongs to the selection, so it sits on the
              // chips' own label row instead of a section of its own.
              if (!manageOnly)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: _SectionLabel('favorite.current_groups'.i18n),
                    ),
                    const SizedBox(width: 12),
                    // Natural width, pinned right; long translations or large
                    // text scale it down instead of overflowing.
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'favorite.match'.i18n,
                              style: typography.body.xs2.copyWith(
                                color: colors.mutedForeground,
                              ),
                            ),
                            const SizedBox(width: 8),
                            MiruSegmentedControl<FavoriteFilterMode>(
                              segments: [
                                MiruSegment(
                                  value: .or,
                                  label: 'favorite.match_any'.i18n,
                                ),
                                MiruSegment(
                                  value: .and,
                                  label: 'favorite.match_all'.i18n,
                                ),
                              ],
                              selected: filterMode,
                              selectedVariant: .primary,
                              unselectedVariant: .ghost,
                              dense: true,
                              intrinsicWidth: true,
                              trackColor: colors.card,
                              onSelected: notifier.setFilterMode,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 8),
              Flexible(
                child: shown.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'favorite.no_groups'.i18n,
                          style: typography.body.xs.copyWith(
                            color: colors.mutedForeground,
                          ),
                        ),
                      )
                    : SingleChildScrollView(
                        key: viewportKey,
                        // Room for the lifted chip's shadow at the edges.
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Builder(
                          key: contentKey,
                          builder: (context) => Wrap(
                            spacing: kFavoriteChipGap,
                            runSpacing: kFavoriteChipGap,
                            children: [
                              for (final (i, group) in shown.indexed)
                                FlipSlide(
                                  // Global: keyed reorder + layout rect lookup.
                                  key: chipKeys.putIfAbsent(
                                    favoriteGroupKey(group.name),
                                    GlobalKey.new,
                                  ),
                                  popIn: !initialKeys.contains(
                                    favoriteGroupKey(group.name),
                                  ),
                                  settleFrom:
                                      settle.value?.key ==
                                          favoriteGroupKey(group.name)
                                      ? settle.value!.from
                                      : null,
                                  child: FavoriteDraggableChip(
                                    group: group,
                                    selected:
                                        !manageOnly &&
                                        selectedKeys.contains(
                                          favoriteGroupKey(group.name),
                                        ),
                                    editing: editing.value,
                                    lifted:
                                        dragging.value ==
                                        favoriteGroupKey(group.name),
                                    isFirst: i == 0,
                                    isLast: i == shown.length - 1,
                                    onToggle: manageOnly
                                        ? () {}
                                        : () => notifier.toggleGroupName(
                                            group.name,
                                          ),
                                    onDelete: () => delete(group),
                                    onMove: (delta) => move(
                                      favoriteGroupKey(group.name),
                                      delta,
                                    ),
                                    onDragStart: () =>
                                        startDrag(favoriteGroupKey(group.name)),
                                    onDragUpdate: updateDrag,
                                    onDragEnd: endDrag,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: 16),
              // Field + labelled action on one 48dp row; the field's hint and
              // the Add label name the row's purpose.
              SizedBox(
                height: 48,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: FTextField(
                        control: .managed(controller: textController),
                        hint: 'favorite.enter_group_name'.i18n,
                        onSubmit: (_) => addGroup(),
                        // Explicit stroke: the default 10%-white border
                        // disappears against the card fill on a dark surface.
                        style: .delta(
                          border: FVariantsValueDelta.delta([
                            FVariantValueDeltaOperation.base(
                              OutlineInputBorder(
                                borderSide: BorderSide(
                                  color: colors.mutedForeground.withValues(
                                    alpha: 0.35,
                                  ),
                                  width: context.theme.style.borderWidth,
                                ),
                                borderRadius:
                                    context.theme.style.borderRadius.md,
                              ),
                            ),
                          ]),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    FButton(
                      mainAxisSize: .min,
                      prefix: const Icon(FLucideIcons.plus, size: 16),
                      // Disabled while empty, taken or saving (no doubles).
                      onPress: canAdd ? addGroup : null,
                      style: .delta(
                        contentStyle: FButtonContentStyleDelta.delta(
                          constraints: const BoxConstraints(minHeight: 48),
                        ),
                      ),
                      child: Text('common.add'.i18n),
                    ),
                  ],
                ),
              ),
              AnimatedSize(
                duration: motionDuration(context, 160),
                alignment: Alignment.topLeft,
                child: nameTaken
                    ? Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'favorite.name_exists'.i18n,
                          style: typography.body.xs2.copyWith(
                            color: colors.destructive,
                          ),
                        ),
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ),
        ),
      ),
    );

    return PopScope(
      // System back leaves Edit first; barrier tap and swipe still close.
      canPop: manageOnly || !inEdit,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) editing.value = false;
      },
      child: sheet,
    );
  }
}

/// Label of a BROWSING chip (the dashboard's favorite-tag strip).
///
/// The count is informative while browsing but noise in a selection sheet —
/// [FavoriteGroupSheet] chips show the bare name (hide secondary
/// counters during selection). Zeros are suppressed either way: an empty
/// group reads as `anime1`, a populated one as `test (3)`. Favorites from
/// hidden extensions never reach the count.
String favoriteGroupLabel(FavoriteGroup group, Set<String> hidden) {
  final count = group.favorites
      .where((f) => !hidden.contains(f.package))
      .length;
  return count == 0 ? group.name : '${group.name} ($count)';
}

/// Section label — uppercase micro-label, same treatment as the search
/// filter panel.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: context.theme.typography.body.xs3.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0.6,
        color: context.theme.colors.mutedForeground,
      ),
    );
  }
}
