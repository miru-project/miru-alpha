import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/ui/core/amination/flip_slide.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/ui/core/widget/dashed_border.dart';
import 'package:miru_alpha/ui/core/widget/miru_segmented_control.dart';
import 'package:miru_alpha/ui/features/home/widget/dashboard/home_section_header.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Opens the group manager as a low-height bottom sheet.
///
/// Every edit commits straight to [favoritePageProvider], so the feed behind
/// the sheet updates live while it is open — there is no Apply/Done step; a
/// barrier tap, back gesture or drag dismisses. The barrier is tinted lighter
/// than forui's default so the live update stays readable behind it
/// (real-time preview, top half of the screen visible).
Future<void> showFavoriteGroupSheet(BuildContext context) {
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
    builder: (context) => const FavoriteGroupSheet(),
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
  const FavoriteGroupSheet({super.key});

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
    final editing = useState(false);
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
          if (p.dy >= o.rect.top - _chipGap / 2 &&
              p.dy <= o.rect.bottom + _chipGap / 2)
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
        child: _DeleteZone(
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
                title: 'favorite.select_groups'.i18n,
                // In-place mode, no glyph (same as Quick Access).
                trailing: groups.isEmpty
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
                'favorite.groups_hint'.i18n,
                style: typography.body.xs2.copyWith(
                  color: colors.mutedForeground,
                ),
              ),
              const SizedBox(height: 12),
              // Match mode belongs to the selection, so it sits on the
              // chips' own label row instead of a section of its own.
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
                            spacing: _chipGap,
                            runSpacing: _chipGap,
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
                                  child: _DraggableChip(
                                    group: group,
                                    selected: selectedKeys.contains(
                                      favoriteGroupKey(group.name),
                                    ),
                                    editing: editing.value,
                                    lifted:
                                        dragging.value ==
                                        favoriteGroupKey(group.name),
                                    isFirst: i == 0,
                                    isLast: i == shown.length - 1,
                                    onToggle: () =>
                                        notifier.toggleGroupName(group.name),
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
      canPop: !inEdit,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) editing.value = false;
      },
      child: sheet,
    );
  }
}

/// Gap between chips, both axes.
const _chipGap = 8.0;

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

/// Short hold once Edit is on (intent is clear); the platform long-press
/// otherwise, so scrolling the list never starts a drag.
const _editDragDelay = Duration(milliseconds: 150);

/// One chip: drag source (long-press, or the knob at once).
class _DraggableChip extends StatelessWidget {
  const _DraggableChip({
    required this.group,
    required this.selected,
    required this.editing,
    required this.lifted,
    required this.isFirst,
    required this.isLast,
    required this.onToggle,
    required this.onDelete,
    required this.onMove,
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
  });

  final FavoriteGroup group;
  final bool selected;
  final bool editing;

  /// This chip is the one being dragged: render its landing hole.
  final bool lifted;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final ValueChanged<int> onMove;
  final VoidCallback onDragStart;
  final ValueChanged<Offset> onDragUpdate;
  final ValueChanged<DraggableDetails> onDragEnd;

  @override
  Widget build(BuildContext context) {
    final key = favoriteGroupKey(group.name);
    final chip = _GroupChip(
      name: group.name,
      selected: selected,
      onToggle: onToggle,
      onDelete: editing ? onDelete : null,
    );
    // Lifted: the hole the chip will drop into — same size, dashed.
    final face = lifted
        ? CustomPaint(
            foregroundPainter: DashedBorderPainter(
              color: context.theme.colors.mutedForeground,
              radius: context.theme.style.borderRadius.md,
            ),
            child: Opacity(opacity: 0, child: chip),
          )
        : chip;
    return Semantics(
      customSemanticsActions: {
        if (!isFirst)
          CustomSemanticsAction(label: 'favorite.move_earlier'.i18n): () =>
              onMove(-1),
        if (!isLast)
          CustomSemanticsAction(label: 'favorite.move_later'.i18n): () =>
              onMove(1),
        CustomSemanticsAction(label: 'common.delete'.i18n): onDelete,
      },
      // Two ways to pick a chip up, one drag: the 6-dot knob grabs at
      // once (a handle reads as "drag me"); anywhere else needs the
      // long-press, so scrolling and tapping stay free.
      child: Stack(
        children: [
          LongPressDraggable<String>(
            data: key,
            delay: editing ? _editDragDelay : kLongPressTimeout,
            hapticFeedbackOnStart: true,
            onDragStarted: onDragStart,
            onDragUpdate: (d) => onDragUpdate(d.globalPosition),
            onDragEnd: onDragEnd,
            feedback: _Lifted(child: chip),
            child: face,
          ),
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: _knobHit,
            child: Draggable<String>(
              data: key,
              // Translucent: a tap on the knob still reaches the chip.
              hitTestBehavior: HitTestBehavior.translucent,
              onDragStarted: () {
                HapticFeedback.selectionClick();
                onDragStart();
              },
              onDragUpdate: (d) => onDragUpdate(d.globalPosition),
              onDragEnd: onDragEnd,
              feedback: _Lifted(child: chip),
              child: const SizedBox.expand(),
            ),
          ),
        ],
      ),
    );
  }
}

/// Knob grab area: chip's leading padding + the 16px grip + its gap, so it
/// ends where the label begins.
const _knobHit = 36.0;

/// The dragged copy: lives in the Overlay, so it re-provides the theme,
/// and lifts (scale + shadow) to read as picked up.
class _Lifted extends StatelessWidget {
  const _Lifted({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FTheme(
      data: context.theme,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 1, end: 1.08),
        duration: motionDuration(context, 160),
        curve: Curves.easeOutBack,
        builder: (context, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: context.theme.style.borderRadius.md,
            boxShadow: [
              BoxShadow(
                color: context.theme.colors.foreground.withAlpha(45),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Stock forui chip: solid primary when selected, outline otherwise (fill
/// vs outline, distinct in greyscale — U-21). The leading 6-dot knob is
/// the drag handle; it's the same in both states, so a toggle never
/// reflows the wrap (U-35). [onDelete] (Edit on) adds the × as its own
/// target in the suffix.
class _GroupChip extends StatelessWidget {
  const _GroupChip({
    required this.name,
    required this.selected,
    required this.onToggle,
    this.onDelete,
  });

  final String name;
  final bool selected;
  final VoidCallback onToggle;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return FButton(
      variant: selected ? .primary : .outline,
      size: .sm,
      mainAxisSize: .min,
      onPress: onToggle,
      prefix: Icon(
        FLucideIcons.gripVertical,
        // Recedes behind the label (a signifier, not content); muted is
        // already at the 3:1 icon floor, so only the solid chip's is eased.
        color: selected
            ? colors.primaryForeground.withValues(alpha: 0.7)
            : colors.mutedForeground,
      ),
      // Edit: the 28px × box replaces vertical padding (6 + 28 + 6 = the
      // stock 40 touch height), so entering Edit doesn't reflow the rows.
      style: onDelete == null
          ? const .context()
          : .delta(
              contentStyle: FButtonContentStyleDelta.delta(
                padding: EdgeInsetsGeometryDelta.value(
                  const EdgeInsets.fromLTRB(12, 6, 4, 6),
                ),
              ),
            ),
      suffix: onDelete == null
          ? null
          : Semantics(
              button: true,
              label: 'common.delete'.i18n,
              child: FTappable(
                onPress: onDelete,
                // 28×28: Apple's absolute floor, its own target beside
                // the label's.
                child: SizedBox(
                  width: 28,
                  height: 28,
                  child: Icon(
                    FLucideIcons.x,
                    size: 16,
                    color: selected
                        ? colors.primaryForeground
                        : colors.mutedForeground,
                  ),
                ),
              ),
            ),
      child: Text(name),
    );
  }
}

/// Red dashed drop zone shown above the sheet only while a chip is dragged.
/// Big, full width and far from the chips: easy to hit on purpose, hard to
/// hit by accident; hover deepens it and swaps the copy to "Release".
class _DeleteZone extends StatelessWidget {
  const _DeleteZone({required this.onDelete});

  final ValueChanged<String> onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final radius = context.theme.style.borderRadius.lg;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: motionDuration(context, 200),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 16 * (1 - t)),
          child: child,
        ),
      ),
      child: DragTarget<String>(
        onWillAcceptWithDetails: (_) {
          HapticFeedback.selectionClick();
          return true;
        },
        onAcceptWithDetails: (d) => onDelete(d.data),
        builder: (context, candidates, _) {
          final hot = candidates.isNotEmpty;
          return AnimatedScale(
            scale: hot ? 1.03 : 1,
            duration: motionDuration(context, 140),
            child: CustomPaint(
              foregroundPainter: DashedBorderPainter(
                color: colors.destructive,
                radius: radius,
              ),
              child: AnimatedContainer(
                duration: motionDuration(context, 140),
                height: 64,
                decoration: BoxDecoration(
                  color: colors.destructive.withAlpha(hot ? 56 : 24),
                  borderRadius: radius,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      FLucideIcons.trash2,
                      size: 18,
                      color: colors.destructive,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        hot
                            ? 'favorite.release_to_delete'.i18n
                            : 'favorite.drop_to_delete'.i18n,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.theme.typography.body.xs.copyWith(
                          color: colors.destructive,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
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
