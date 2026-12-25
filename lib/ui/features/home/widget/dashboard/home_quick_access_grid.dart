import 'dart:math' as math;

import 'package:extended_image/extended_image.dart';
import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/provider/extension_page_notifier_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/provider/home/home_shortcuts_provider.dart';
import 'package:miru_alpha/provider/tracking/anilist_provider.dart';
import 'package:miru_alpha/provider/tracking/tracker_provider.dart';
import 'package:miru_alpha/ui/core/amination/animated_box.dart';
import 'package:miru_alpha/ui/core/amination/flip_slide.dart';
import 'package:miru_alpha/ui/core/widget/dashed_border.dart';
import 'package:miru_alpha/ui/core/widget/miru_card.dart';
import 'package:miru_alpha/ui/features/extension/widget/text_cover.dart';
import 'package:miru_alpha/ui/features/home/widget/dashboard/home_section_header.dart';
import 'package:miru_alpha/ui/features/search/widget/search_filter_controls.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/http/request.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/list_helpers.dart';
import 'package:miru_alpha/ui/core/scaffold/page_gutter.dart';

/// Gap between the bento tiles (mock `gap-2`).
const _gap = 8.0;

/// Mockup tile `min-h-[76px]` — the caption row keeps its distance from the
/// label row on every font scale.
const _tileMinHeight = 76.0;

/// The mockup's emerald status dot; the same constant the detail page uses
/// for its emerald ratio pill.
const _statusGreen = Color(0xFF34D399);

/// "Quick Access" — a three-column grid of bento tiles the user allocates
/// ([HomeShortcuts], persisted): built-ins or specific pinned sources,
/// [kHomeShortcutMin]..[kHomeShortcutMax] tiles.
///
/// Edit mode (header Edit, or long-press-drag any tile; Done or system back
/// leaves it):
/// - drag a tile → the others shift live to open a gap under it, always
///   packed left-to-right, top-to-bottom (launcher style); release → it
///   snaps into the gap;
/// - drag a tray chip over the grid → same, inserted at the gap; on a full
///   grid it replaces the tile under it;
/// - tap a tile (or +), then a tray chip → replaces (or adds) without
///   dragging (drag-only would lock out switch/screen-reader users);
/// - × on a tile, or drag it back onto the tray → removed.
class HomeQuickAccessGrid extends HookConsumerWidget {
  const HomeQuickAccessGrid({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final slots = ref.watch(homeShortcutsProvider);
    final notifier = ref.read(homeShortcutsProvider.notifier);
    final editing = useState(false);
    final selectedState = useState(0);
    // In-flight drag + the slot it hovers (null off the grid).
    final drag = useState<({_ShortcutDrag data, int? at})?>(null);
    // Last released tile + where, so it slides home from the finger.
    final settle = useState<({HomeShortcut shortcut, Offset from})?>(null);
    final wrapKey = useMemoized(GlobalKey.new);
    final canAdd = slots.length < kHomeShortcutMax;
    final canRemove = slots.length > kHomeShortcutMin;
    // Removal can leave the selection past the end: clamp to + or last.
    final selected = math.min(
      selectedState.value,
      canAdd ? slots.length : slots.length - 1,
    );

    final dragging = drag.value;
    // Full grid: a new shortcut replaces instead of opening a gap.
    final replacing = dragging != null && !dragging.data.placed && !canAdd;
    final gap = replacing ? null : dragging?.at;
    // Live preview; saved only on release.
    final shown = [...slots];
    if (gap != null) {
      shown.remove(dragging!.data.shortcut);
      shown.insert(math.min(gap, shown.length), dragging.data.shortcut);
    }
    final showAdd = editing.value && shown.length < kHomeShortcutMax;

    void enterEdit(int slot) {
      editing.value = true;
      selectedState.value = slot;
    }

    void exitEdit() {
      editing.value = false;
      drag.value = null;
    }

    void startDrag(_ShortcutDrag data) {
      settle.value = null;
      if (data.placed) enterEdit(slots.indexOf(data.shortcut));
      drag.value = (data: data, at: null);
    }

    /// Cell under the dragged copy's centre, from layout alone: tiles still
    /// sliding never move the target, so the gap can't flicker.
    int slotAt(_ShortcutDrag data, Offset offset, double tileWidth) {
      final box = wrapKey.currentContext!.findRenderObject()! as RenderBox;
      final p = box.globalToLocal(offset + data.centre);
      final rows = ((shown.length + (showAdd ? 1 : 0)) / _columns).ceil();
      final rowExtent = (box.size.height + _gap) / rows;
      final col = ((p.dx + _gap / 2) / (tileWidth + _gap)).floor();
      final row = ((p.dy + _gap / 2) / rowExtent).floor();
      final slot =
          row.clamp(0, rows - 1) * _columns + col.clamp(0, _columns - 1);
      final last = !data.placed && canAdd ? slots.length : slots.length - 1;
      return math.min(slot, last);
    }

    void hover(int? at) {
      final d = drag.value;
      if (d == null || d.at == at) return;
      if (at != null) HapticFeedback.selectionClick();
      drag.value = (data: d.data, at: at);
    }

    /// Released copy → its tile slides from there into its cell.
    void settleFrom(_ShortcutDrag data, Offset offset, double tileWidth) {
      final box = wrapKey.currentContext!.findRenderObject()! as RenderBox;
      settle.value = (
        shortcut: data.shortcut,
        from:
            box.globalToLocal(offset + data.centre) -
            Offset(tileWidth / 2, _tileMinHeight / 2),
      );
    }

    void drop(DragTargetDetails<_ShortcutDrag> d, double tileWidth) {
      if (drag.value == null) return; // edit mode left mid-drag
      final data = d.data;
      final slot = slotAt(data, d.offset, tileWidth);
      settleFrom(data, d.offset, tileWidth);
      drag.value = null;
      replacing
          ? notifier.assign(slot, data.shortcut)
          : notifier.insert(slot, data.shortcut);
      // Appended: follow + one along so chip taps keep adding.
      selectedState.value = !data.placed && slot == slots.length
          ? slot + 1
          : slot;
      HapticFeedback.lightImpact();
    }

    void pick(HomeShortcut shortcut) {
      notifier.assign(selected, shortcut);
      selectedState.value = selected == slots.length ? selected + 1 : selected;
      HapticFeedback.lightImpact();
    }

    void remove(HomeShortcut shortcut) {
      drag.value = null;
      notifier.remove(slots.indexOf(shortcut));
      HapticFeedback.lightImpact();
    }

    // Visible installed sources: the tray's pinnable set.
    final meta = ref.watch(extensionPageProvider.select((s) => s.metaData));
    final hidden = watchHiddenExtensions(ref);
    final sources = [
      for (final m in meta)
        if (!hidden.contains(m.packageName) &&
            !slots.contains(HomeShortcut.source(m.packageName)))
          m,
    ];
    final builtIns = [
      for (final s in HomeShortcut.builtIns)
        if (!slots.contains(s)) s,
    ];

    final grid = LayoutBuilder(
      builder: (context, constraints) {
        // Gutters belong to the drop zone: an edge drag stays on the grid.
        final tileWidth =
            (constraints.maxWidth - kPageGutter * 2 - _gap * (_columns - 1)) /
            _columns;
        return DragTarget<_ShortcutDrag>(
          onMove: (d) => hover(slotAt(d.data, d.offset, tileWidth)),
          onLeave: (_) => hover(null),
          onAcceptWithDetails: (d) => drop(d, tileWidth),
          builder: (context, _, _) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: kPageGutter),
            child: _EditingScope(
              editing: editing.value,
              // New rows (add / remove / +) grow instead of snapping.
              child: AnimatedSize(
                duration: motionDuration(context, 220),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    key: wrapKey,
                    spacing: _gap,
                    runSpacing: _gap,
                    children: [
                      for (final (i, shortcut) in shown.indexed)
                        FlipSlide(
                          key: ValueKey(shortcut.id),
                          popIn: editing.value,
                          settleFrom: settle.value?.shortcut == shortcut
                              ? settle.value!.from
                              : null,
                          child: SizedBox(
                            width: tileWidth,
                            child: _Slot(
                              shortcut: shortcut,
                              slots: slots,
                              width: tileWidth,
                              editing: editing.value,
                              dragging: dragging != null,
                              ghost: dragging?.data.shortcut == shortcut,
                              ringed: dragging == null
                                  ? editing.value && selected == i
                                  : replacing && dragging.at == i,
                              onSelect: () {
                                selectedState.value = i;
                                HapticFeedback.selectionClick();
                              },
                              onDragStart: startDrag,
                              onDragCancel: (data, offset) {
                                if (!context.mounted || drag.value == null) {
                                  return;
                                }
                                settleFrom(data, offset, tileWidth);
                                drag.value = null;
                              },
                              onRemove: canRemove
                                  ? () => remove(shortcut)
                                  : null,
                            ),
                          ),
                        ),
                      if (showAdd)
                        FlipSlide(
                          key: const ValueKey('+'),
                          popIn: true,
                          child: SizedBox(
                            width: tileWidth,
                            child: _AddSlot(
                              selected:
                                  dragging == null && selected == slots.length,
                              onSelect: () {
                                selectedState.value = slots.length;
                                HapticFeedback.selectionClick();
                              },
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
      },
    );

    return PopScope(
      // System back leaves edit mode first, not the app.
      canPop: !editing.value,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && editing.value) exitEdit();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: kPageGutter),
            child: HomeSectionHeader(
              title: 'home.quick_access'.i18n,
              // Edits in place (no sheet/page), so no glyph.
              trailing: HomeSectionAction(
                label: editing.value ? 'common.done'.i18n : 'common.edit'.i18n,
                icon: null,
                toggled: editing.value,
                onPress: () => editing.value ? exitEdit() : enterEdit(selected),
              ),
            ),
          ),
          const SizedBox(height: 12),
          grid,
          AnimatedSize(
            duration: motionDuration(context, 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: editing.value
                ? Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: _Tray(
                      builtIns: builtIns,
                      sources: sources,
                      dragging: dragging != null,
                      onPick: pick,
                      onDragStart: startDrag,
                      onDragCancel: () {
                        if (context.mounted) drag.value = null;
                      },
                      onRemove: canRemove ? remove : null,
                      onReset: notifier.reset,
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

/// Quick Access is three columns wide; more tiles wrap into new rows.
const _columns = 3;

/// Drag payload: a [placed] tile or a tray chip.
class _ShortcutDrag {
  _ShortcutDrag(this.shortcut, {required this.placed});
  final HomeShortcut shortcut;
  final bool placed;

  /// Centre of the dragged copy from its top-left; set at pick-up.
  Offset centre = Offset.zero;

  /// [childDragAnchorStrategy] that also records [centre].
  Offset anchor(Draggable<Object> d, BuildContext context, Offset position) {
    centre = context.size!.center(Offset.zero);
    return childDragAnchorStrategy(d, context, position);
  }
}

/// Tells [_CommandCard] it's in edit mode: grip instead of chevron (the ×
/// badge covers it on removable tiles).
class _EditingScope extends InheritedWidget {
  const _EditingScope({required this.editing, required super.child});
  final bool editing;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_EditingScope>()?.editing ??
      false;

  @override
  bool updateShouldNotify(_EditingScope old) => old.editing != editing;
}

/// Short hold in edit mode (deliberate, but not the 500ms first long-press);
/// the default hold out of it so a scroll never starts a drag.
const _editDragDelay = Duration(milliseconds: 150);

/// Selected / about-to-be-replaced ring, drawn over the tile so nothing shifts;
/// transparent when off so [AnimatedContainer] fades it.
BoxDecoration _ring(BuildContext context, bool on) => BoxDecoration(
  border: Border.all(
    color: context.theme.colors.primary.withAlpha(on ? 255 : 0),
    width: 2,
  ),
  borderRadius: context.theme.style.borderRadius.md,
);

/// One tile, dragged via long-press. In edit mode a tap selects it (tray
/// taps fill it) instead of navigating, and a × badge removes it.
class _Slot extends StatelessWidget {
  const _Slot({
    required this.shortcut,
    required this.slots,
    required this.width,
    required this.editing,
    required this.dragging,
    required this.ghost,
    required this.ringed,
    required this.onSelect,
    required this.onDragStart,
    required this.onDragCancel,
    required this.onRemove,
  });

  final HomeShortcut shortcut;
  final List<HomeShortcut> slots;
  final double width;
  final bool editing;

  /// Any drag in flight: one at a time, and no × presses under it.
  final bool dragging;

  /// This tile is the one being dragged: dimmed, marking the gap.
  final bool ghost;

  /// Selected, or about to be replaced by the drop.
  final bool ringed;
  final VoidCallback onSelect;
  final ValueChanged<_ShortcutDrag> onDragStart;
  final void Function(_ShortcutDrag data, Offset offset) onDragCancel;

  /// Null at [kHomeShortcutMin] tiles: no badge.
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final tile = _shortcutTile(shortcut, slots);
    final data = _ShortcutDrag(shortcut, placed: true);
    return Semantics(
      selected: ringed,
      child: Opacity(
        opacity: ghost ? 0.35 : 1,
        child: Stack(
          children: [
            LongPressDraggable<_ShortcutDrag>(
              data: data,
              dragAnchorStrategy: data.anchor,
              delay: editing ? _editDragDelay : kLongPressTimeout,
              maxSimultaneousDrags: dragging ? 0 : 1,
              hapticFeedbackOnStart: true,
              onDragStarted: () => onDragStart(data),
              onDraggableCanceled: (_, offset) => onDragCancel(data, offset),
              feedback: _DragFeedback(
                width: width,
                child: _EditingScope(editing: true, child: tile),
              ),
              child: AnimatedContainer(
                duration: motionDuration(context, 140),
                foregroundDecoration: _ring(context, ringed),
                child: editing
                    ? GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onSelect,
                        child: AbsorbPointer(child: tile),
                      )
                    : tile,
              ),
            ),
            // Always mounted so it can pop in / out with edit mode.
            if (onRemove != null)
              Positioned(
                bottom: _badgeInset,
                right: _badgeInset,
                child: IgnorePointer(
                  ignoring: !editing || dragging,
                  child: AnimatedScale(
                    scale: editing ? 1 : 0,
                    duration: motionDuration(context, 180),
                    curve: editing ? Curves.easeOutBack : Curves.easeIn,
                    child: _RemoveBadge(onPress: onRemove!),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// × badge over the bottom row's 14px trailing slot (where the grip sits):
/// 28px hit box, its centre on the slot's (tile padding 10 + 7 = 17).
const _badgeHit = 28.0;
const _badgeInset = 17.0 - _badgeHit / 2;

class _RemoveBadge extends StatelessWidget {
  const _RemoveBadge({required this.onPress});

  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return Semantics(
      button: true,
      label: 'common.remove'.i18n,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPress,
        child: SizedBox.square(
          dimension: _badgeHit,
          child: Center(
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: colors.secondary,
                border: Border.all(color: colors.border),
                shape: BoxShape.circle,
              ),
              child: Icon(
                FLucideIcons.x,
                size: 12,
                color: colors.secondaryForeground,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Edit-mode "+" tile: tap-then-pick appends; a drop here is the grid's.
class _AddSlot extends StatelessWidget {
  const _AddSlot({required this.selected, required this.onSelect});

  final bool selected;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: 'common.add'.i18n,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onSelect,
        // Dashed outline: an empty slot, not a tile.
        child: CustomPaint(
          painter: DashedBorderPainter(
            color: colors.border,
            radius: context.theme.style.borderRadius.md,
          ),
          child: AnimatedContainer(
            duration: motionDuration(context, 140),
            constraints: const BoxConstraints(minHeight: _tileMinHeight),
            foregroundDecoration: _ring(context, selected),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  FLucideIcons.plus,
                  size: 16,
                  color: colors.mutedForeground,
                ),
                const SizedBox(height: 4),
                Text('common.add'.i18n, style: _captionStyle(context)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The dragged copy: lives in the Overlay, so it re-provides the theme and
/// lifts slightly to read as picked up.
class _DragFeedback extends StatelessWidget {
  const _DragFeedback({required this.child, this.width});

  final Widget child;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return FTheme(
      data: context.theme,
      child: Transform.scale(
        scale: 1.04,
        child: Container(
          width: width,
          decoration: BoxDecoration(
            borderRadius: context.theme.style.borderRadius.md,
            boxShadow: [
              BoxShadow(
                color: context.theme.colors.foreground.withAlpha(40),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Edit-mode tray: unplaced built-ins and installed sources as chips — drag
/// into the grid, or tap to fill the selected tile / +. Also a drop zone: a
/// tile dragged here is removed.
class _Tray extends StatelessWidget {
  const _Tray({
    required this.builtIns,
    required this.sources,
    required this.dragging,
    required this.onPick,
    required this.onDragStart,
    required this.onDragCancel,
    required this.onRemove,
    required this.onReset,
  });

  final List<HomeShortcut> builtIns;
  final List<ExtensionMeta> sources;

  /// Any drag in flight: one at a time.
  final bool dragging;
  final ValueChanged<HomeShortcut> onPick;
  final ValueChanged<_ShortcutDrag> onDragStart;
  final VoidCallback onDragCancel;
  final ValueChanged<HomeShortcut>? onRemove;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final colors = context.theme.colors;
    final muted = typography.body.xs2.copyWith(color: colors.mutedForeground);

    // Keyed + FLIP: chips reflow smoothly and pop back in when a tile
    // returns to the tray.
    Widget chip(HomeShortcut s, Widget face) {
      final data = _ShortcutDrag(s, placed: false);
      return FlipSlide(
        key: ValueKey(s.id),
        popIn: true,
        child: LongPressDraggable<_ShortcutDrag>(
          data: data,
          dragAnchorStrategy: data.anchor,
          delay: _editDragDelay,
          maxSimultaneousDrags: dragging ? 0 : 1,
          hapticFeedbackOnStart: true,
          onDragStarted: () => onDragStart(data),
          onDraggableCanceled: (_, _) => onDragCancel(),
          feedback: _DragFeedback(child: face),
          childWhenDragging: Opacity(opacity: 0.35, child: face),
          child: face,
        ),
      );
    }

    return DragTarget<_ShortcutDrag>(
      onWillAcceptWithDetails: (d) => d.data.placed && onRemove != null,
      onAcceptWithDetails: (d) => onRemove!(d.data.shortcut),
      builder: (context, candidates, _) => Container(
        width: double.infinity,
        // Drop-to-remove hover: tint, no layout shift.
        color: candidates.isNotEmpty ? colors.destructive.withAlpha(20) : null,
        padding: const EdgeInsets.symmetric(horizontal: kPageGutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('home.shortcuts_hint'.i18n, style: muted)),
                const SizedBox(width: 8),
                HomeSectionAction(
                  label: 'common.reset'.i18n,
                  icon: null,
                  onPress: onReset,
                ),
              ],
            ),
            if (builtIns.isNotEmpty) ...[
              const SizedBox(height: 8),
              _TrayLabel('home.shortcuts'.i18n),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in builtIns)
                    chip(
                      s,
                      _TrayChip(
                        icon: Icon(_builtInMeta(s).$1),
                        label: _builtInMeta(s).$2,
                        onPress: () => onPick(s),
                      ),
                    ),
                ],
              ),
            ],
            if (sources.isNotEmpty) ...[
              const SizedBox(height: 12),
              _TrayLabel('search.sources'.i18n),
              const SizedBox(height: 6),
              // One scrolling row: a long source list never pushes the
              // rest of the dashboard down.
              SizedBox(
                height: 32,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  itemCount: sources.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final m = sources[i];
                    final s = HomeShortcut.source(m.packageName);
                    return chip(
                      s,
                      _TrayChip(
                        icon: _sourceIcon(m),
                        label: m.name,
                        onPress: () => onPick(s),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TrayLabel extends StatelessWidget {
  const _TrayLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: context.theme.typography.body.xs3.copyWith(
      color: context.theme.colors.mutedForeground,
      fontWeight: FontWeight.w600,
    ),
  );
}

class _TrayChip extends StatelessWidget {
  const _TrayChip({required this.icon, required this.label, this.onPress});

  final Widget icon;
  final String label;
  final VoidCallback? onPress;

  @override
  Widget build(BuildContext context) => FButton(
    variant: .outline,
    size: .xs,
    mainAxisSize: .min,
    onPress: onPress,
    prefix: icon,
    suffix: const Icon(FLucideIcons.gripVertical),
    child: Text(label),
  );
}

/// Icon + label of each built-in (tray chips; tiles use the same pair).
(IconData, String) _builtInMeta(HomeShortcut s) => switch (s.kind!) {
  HomeShortcutKind.recentSource => (
    FLucideIcons.clock,
    'home.recent_source'.i18n,
  ),
  HomeShortcutKind.extensions => (FLucideIcons.puzzle, 'extension.name'.i18n),
  HomeShortcutKind.downloads => (FLucideIcons.download, 'download.name'.i18n),
  HomeShortcutKind.trackers => (FLucideIcons.refreshCw, 'home.trackers'.i18n),
  HomeShortcutKind.history => (FLucideIcons.history, 'common.history'.i18n),
};

/// Tile for [shortcut]; [slots] lets the recent-source tile avoid
/// duplicating an Extensions tile that is already shown.
Widget _shortcutTile(HomeShortcut shortcut, List<HomeShortcut> slots) {
  final pkg = shortcut.package;
  if (pkg != null) return _PinnedSourceCard(package: pkg);
  return switch (shortcut.kind!) {
    HomeShortcutKind.recentSource => _RecentSlotCard(
      extensionsShown: slots.contains(HomeShortcut.extensions),
    ),
    HomeShortcutKind.extensions => const _ExtensionCard(),
    HomeShortcutKind.downloads => const _DownloadsCard(),
    HomeShortcutKind.trackers => const _TrackersCard(),
    HomeShortcutKind.history => const _HistoryCard(),
  };
}

/// A source the user pinned. Uninstalled since → a muted tile that opens
/// the extension page (the user can reinstall or remove it in edit mode).
class _PinnedSourceCard extends ConsumerWidget {
  const _PinnedSourceCard({required this.package});

  final String package;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meta = ref.watch(
      extensionPageProvider.select(
        (s) => s.metaData.where((m) => m.packageName == package).firstOrNull,
      ),
    );
    if (meta != null) return _SourceCard(meta: meta);
    return AnimatedBox.nopadding(
      onTap: () => context.push('/extension'),
      child: _CommandCard(
        icon: Icon(
          FLucideIcons.puzzle,
          size: 15,
          color: context.theme.colors.mutedForeground,
        ),
        label: package,
        caption: Text(
          'extension.not_installed'.i18n,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _captionStyle(context),
        ),
      ),
    );
  }
}

/// Most recently accessed (visible, installed) extension. With none yet it
/// falls back to the browse-sources entry — or, when Extensions already has
/// a tile, a "None yet" placeholder so two identical tiles never show.
class _RecentSlotCard extends ConsumerWidget {
  const _RecentSlotCard({required this.extensionsShown});

  final bool extensionsShown;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meta = ref.watch(extensionPageProvider.select((s) => s.metaData));
    final hidden = watchHiddenExtensions(ref);
    final recent = [
      for (final pkg in MiruSettings.getRecentExtensions())
        hidden.contains(pkg)
            ? null
            : meta.where((m) => m.packageName == pkg).firstOrNull,
    ].nonNulls.firstOrNull;
    if (recent != null) return _SourceCard(meta: recent);
    if (!extensionsShown) return const _ExtensionCard();
    return AnimatedBox.nopadding(
      onTap: () => context.push('/extension'),
      child: _CommandCard(
        icon: Icon(
          FLucideIcons.clock,
          size: 15,
          color: context.theme.colors.primary,
        ),
        label: 'home.recent_source'.i18n,
        caption: Text(
          'home.none_yet'.i18n,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _captionStyle(context),
        ),
      ),
    );
  }
}

/// Watch history: series count in the caption.
class _HistoryCard extends ConsumerWidget {
  const _HistoryCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(
      historyPageProvider.select((s) => s.latestBySeries.length),
    );
    return AnimatedBox.nopadding(
      onTap: () => context.push('/home/history'),
      child: _CommandCard(
        icon: Icon(
          FLucideIcons.history,
          size: 15,
          color: context.theme.colors.primary,
        ),
        label: 'common.history'.i18n,
        caption: Text(
          'home.series_count'.i18n.fill({'count': '$count'}),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _captionStyle(context),
        ),
      ),
    );
  }
}

/// Visuals only — the tap lives on [AnimatedBox] in each tile subclass, so
/// there is exactly one gesture handler per tile.
///
/// Revised-mock tile anatomy: a left-aligned label row (28px chip + semibold
/// label) over a bottom status row (muted caption + trailing), the whole
/// tile `min-h-[76px]` with `justify-between` pinning the rows to its edges.
class _CommandCard extends StatelessWidget {
  const _CommandCard({
    required this.icon,
    required this.label,
    required this.caption,
    this.trailing,
  });

  /// Content of the 28px chip: a glyph for the stable tiles, the source's
  /// own icon for the recent-extension tile.
  final Widget icon;
  final String label;

  /// The bottom row's status line (count, version, tracker state).
  final Widget caption;

  /// Bottom-row trailing control; defaults to the mock's chevron. The
  /// downloads tile replaces it with the live progress ring.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    return MiruCard(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _tileMinHeight),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    key: const Key('homeGridIconChip'),
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: colors.background,
                      border: Border.all(color: colors.border),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Center(child: icon),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typography.body.xs2.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(child: caption),
                  // Non-flex trailing after the Expanded caption: pinned to
                  // the tile's right edge (same pattern as
                  // HomeSectionHeader's trailing).
                  SizedBox(
                    width: 14,
                    height: 14,
                    // Chevron ⇄ grip cross-fades with edit mode.
                    child: AnimatedSwitcher(
                      duration: motionDuration(context, 160),
                      child: _EditingScope.of(context)
                          ? Icon(
                              FLucideIcons.gripVertical,
                              key: const ValueKey('grip'),
                              size: 12,
                              color: colors.mutedForeground,
                            )
                          : KeyedSubtree(
                              key: const ValueKey('trailing'),
                              child: Center(
                                child:
                                    trailing ??
                                    Icon(
                                      FLucideIcons.chevronRight,
                                      size: 12,
                                      color: colors.mutedForeground,
                                    ),
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The bottom row's caption: the 10px touch token, muted unless overridden.
TextStyle _captionStyle(BuildContext context, {Color? color}) => context
    .theme
    .typography
    .body
    .xs3
    .copyWith(color: color ?? context.theme.colors.mutedForeground);

/// One source (recent or pinned): its own icon in the chip, its
/// name as the label, tap enters its catalogue directly.
class _SourceCard extends StatelessWidget {
  const _SourceCard({required this.meta});

  final ExtensionMeta meta;

  @override
  Widget build(BuildContext context) {
    return AnimatedBox.nopadding(
      onTap: () =>
          context.push('/search/single', extra: SearchPageParam(meta: meta)),
      child: _CommandCard(
        icon: _sourceIcon(meta),
        label: meta.name,
        caption: Text(
          searchVersionLabel(meta.version),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _captionStyle(context),
        ),
      ),
    );
  }
}

/// The source's icon, or the stable text-cover when it has none / fails.
Widget _sourceIcon(ExtensionMeta meta) {
  if (meta.icon != null && meta.icon!.isNotEmpty) {
    return ExtendedImage.network(
      MiruRequest.proxyUrl(meta.icon!).toString(),
      retries: 1,
      width: 16,
      height: 16,
      fit: BoxFit.contain,
      loadStateChanged: (state) =>
          state.extendedImageLoadState == LoadState.failed
          ? TextCover(seed: meta.name, size: 16)
          : null,
    );
  }
  return TextCover(seed: meta.name, size: 16);
}

/// No recent source yet: the generic browse-sources entry. The mock's
/// emerald status dot marks installed sources.
class _ExtensionCard extends ConsumerWidget {
  const _ExtensionCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meta = ref.watch(extensionPageProvider.select((s) => s.metaData));
    final hidden = watchHiddenExtensions(ref);
    final visibleCount = meta
        .where((m) => !hidden.contains(m.packageName))
        .length;

    return AnimatedBox.nopadding(
      onTap: () => context.push('/extension'),
      child: _CommandCard(
        icon: Icon(
          FLucideIcons.puzzle,
          size: 15,
          color: context.theme.colors.primary,
        ),
        label: 'extension.name'.i18n,
        caption: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (visibleCount > 0) ...[
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: _statusGreen,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                'home.sources_value'.i18n.fill({'count': '$visibleCount'}),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _captionStyle(
                  context,
                  color: context.theme.colors.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Live downloads shortcut: the active-task count in the caption and, while
/// tasks run, the mock's progress donut in the trailing slot. Tap opens the
/// download manager — the mobile bottom nav has no downloads tab, so this
/// tile is the dashboard's entry to it.
class _DownloadsCard extends ConsumerWidget {
  const _DownloadsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(
      downloadProvider.select((s) => s.value?.active ?? const []),
    );
    final count = active.length;

    // Mean fraction across the active tasks — the same progress/total
    // arithmetic the download page's tiles use.
    var sum = 0.0;
    for (final task in active) {
      final total = task.total;
      if (total > 0) {
        sum += (task.progress / total).clamp(0.0, 1.0);
      }
    }
    final ratio = count == 0 ? 0.0 : sum / count;

    return AnimatedBox.nopadding(
      onTap: () => context.push('/home/download'),
      child: _CommandCard(
        icon: Icon(
          FLucideIcons.download,
          size: 15,
          color: context.theme.colors.primary,
        ),
        label: 'download.name'.i18n,
        caption: Text(
          'download.active_count'.i18n.fill({'count': '$count'}),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _captionStyle(
            context,
            color: count > 0 ? context.theme.colors.primary : null,
          ),
        ),
        // Mock: with tasks running the ring replaces the chevron.
        trailing: count > 0
            ? _ProgressRing(
                progress: ratio,
                track: context.theme.colors.border,
                fill: context.theme.colors.primary,
              )
            : null,
      ),
    );
  }
}

/// The mockup's 14px progress donut: a `border`-coloured track under a
/// primary arc starting at 12 o'clock (mock `-rotate-90`), round-capped.
class _ProgressRing extends StatelessWidget {
  const _ProgressRing({
    required this.progress,
    required this.track,
    required this.fill,
  });

  /// Mean completion across the active tasks, 0..1.
  final double progress;
  final Color track;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      key: const Key('homeDownloadsProgressRing'),
      size: const Size(14, 14),
      painter: _ProgressRingPainter(
        progress: progress,
        track: track,
        fill: fill,
      ),
    );
  }
}

class _ProgressRingPainter extends CustomPainter {
  const _ProgressRingPainter({
    required this.progress,
    required this.track,
    required this.fill,
  });

  final double progress;
  final Color track;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 2.0;
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - strokeWidth) / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = track,
    );
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress.clamp(0.0, 1.0),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round
          ..color = fill,
      );
    }
  }

  @override
  bool shouldRepaint(_ProgressRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.track != track ||
      oldDelegate.fill != fill;
}

/// Compact metric for the trackers caption (UX audit round 2: the full
/// "N Watched · M Read" string truncates inside a 1/3-width tile): 2891 ->
/// "2.9k", 940 -> "940".
String compactCount(int value) =>
    value >= 1000 ? '${(value / 1000).toStringAsFixed(1)}k' : '$value';

class _TrackersCard extends ConsumerWidget {
  const _TrackersCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(anilistAccountProvider);
    final linked = ref
        .watch(trackersProvider)
        .any((t) => ref.watch(trackerAccountProvider(t.id)).value != null);
    final value = account.maybeWhen(
      data: (user) => user == null
          ? (linked ? 'tracking.connected' : 'home.not_linked').i18n
          : 'home.synced_count'.i18n.fill({
              'count': compactCount(
                user.statistics.anime.episodesWatched +
                    user.statistics.manga.chaptersRead,
              ),
            }),
      orElse: () => 'home.not_linked'.i18n,
    );

    return AnimatedBox.nopadding(
      onTap: () => context.push('/tracking'),
      child: _CommandCard(
        icon: Icon(
          FLucideIcons.refreshCw,
          size: 15,
          color: context.theme.colors.primary,
        ),
        label: 'home.trackers'.i18n,
        caption: Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _captionStyle(context),
        ),
      ),
    );
  }
}
