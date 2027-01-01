import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart';
import 'package:miru_alpha/provider/search/search_page_single_provider.dart';
import 'package:miru_alpha/ui/features/search/extension_filter_view.dart';
import 'package:miru_alpha/ui/features/search/widget/search_filter_controls.dart';
import 'package:miru_alpha/ui/features/search/widget/search_forui.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/ui/core/scaffold/page_gutter.dart';

/// Mobile `/search/single` filters (design D,
/// .agents/design/reviews/2026-12-19_search/FILTER_RULES.md):
///
/// * [SingleFilterBar]: `Filters · N` (opens the menu) + one chip per set
///   filter. Chip body opens the menu at that filter; × resets it (one tap).
/// * [showSingleFilterMenu]: every filter inline in one tall bottom sheet,
///   each section with a muted Clear / Reset, one Apply.
///
/// Apply / × go through the provider's staging commit
/// (beginFilterStaging -> setSelected -> applyFilters): one createFilter
/// round trip and one refetch.

// control choice by option count and label length
const int _kInlineMax = 30;
const int _kShortLabel = 16;

enum _Control { toggles, rows, search, range, text }

/// [rowsOnly]: one-filter sheet -> every option filter is the forui tile
/// group (search bar on top when long); the pill wrap / search field only
/// appear in the multi-filter menu (owner's call).
_Control _controlFor(ExtensionFilterView v, {bool rowsOnly = false}) =>
    switch (v.kind) {
      ExtensionFilter_Kind.range => _Control.range,
      ExtensionFilter_Kind.text => _Control.text,
      _ when rowsOnly => _Control.rows,
      // one value: always the forui tile-group list (owner's call); a search
      // bar is added above it when there are too many options
      _ when isSingleFilter(v) => _Control.rows,
      // menu, long multi-select: the forui searchable multi-select field
      // (picked tags in the field, search popover) - mockup D Tags
      _ when v.options.length > _kInlineMax => _Control.search,
      _ when v.options.every((o) => o.label.length <= _kShortLabel) =>
        _Control.toggles,
      _ => _Control.rows,
    };

/// One value at a time: selects, and multi-selects declared 0/0 (the app's
/// existing [ExtensionFilterView.isSingleSelect] rule).
bool isSingleFilter(ExtensionFilterView v) =>
    v.kind == ExtensionFilter_Kind.select || v.isSingleSelect;

/// Multi-select cap; 0 = no cap.
int filterMaxOf(ExtensionFilterView v) =>
    isSingleFilter(v) ? 1 : math.max(0, v.max);

/// Multi-select floor; 0 = none.
int filterMinOf(ExtensionFilterView v) =>
    isSingleFilter(v) || v.kind != ExtensionFilter_Kind.multiSelect
    ? 0
    : math.max(0, v.min);

/// Pinned filters first (newest pin first), then the extension's order.
List<String> _pinnedFirst(List<String> keys, List<String> pins) => [
  for (final p in pins)
    if (keys.contains(p)) p,
  for (final k in keys)
    if (!pins.contains(k)) k,
];

bool isUsableFilter(ExtensionFilter? f) =>
    f != null && f.whichKind() != ExtensionFilter_Kind.notSet;

/// "Genre" while at its default; "Adventure +2" / "Airing" once moved off it;
/// text and range keep their title ("Author: Yamada", "Year: 2005–2010").
String singleFilterChipLabel(ExtensionFilter filter, List<String> value) {
  final view = ExtensionFilterView.from(filter);
  if (value.isEmpty || filterValueIsDefault(filter, value)) return view.title;
  return switch (view.kind) {
    ExtensionFilter_Kind.text => '${view.title}: ${value.first}',
    ExtensionFilter_Kind.range when value.length == 2 =>
      '${view.title}: ${value[0]}–${value[1]}',
    _ => () {
      final labels = [
        for (final o in view.options)
          if (value.contains(o.key)) o.label,
      ];
      if (labels.isEmpty) return view.title;
      final more = labels.length - 1;
      return '${labels.first}${more > 0 ? ' +$more' : ''}';
    }(),
  };
}

/// Staged commit: state first, then one publish (createFilter + refetch).
Future<void> commitFilterSelection(
  SearchPageSingleProvider notifier,
  Map<String, List<String>> next,
) async {
  notifier.beginFilterStaging();
  notifier.setSelected(next);
  await notifier.applyFilters();
}

/// Every declared filter as the app's filter pill (favorites' tag): title
/// while at its default, the value in the primary colour once set (e.g.
/// "Drama +1"). Pinned filters first, then the extension's order; the
/// order never changes on its own. Tap = the menu at that filter. Nothing
/// when the extension declares no filters.
class SingleFilterBar extends HookConsumerWidget {
  const SingleFilterBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(searchPageSingleProviderProvider);
    // re-read pins when a setting changes (pin from a sheet reorders chips)
    useValueListenable(MiruSettings.revision);
    final keys = _pinnedFirst([
      for (final k in state.filterOrder)
        if (isUsableFilter(state.filter[k])) k,
    ], MiruSettings.getPinnedFilters(state.pkg));
    if (keys.isEmpty) return const SizedBox.shrink();

    return Padding(
      // scroller inside the gutter (not from x 0: back-edge swipe)
      padding: const EdgeInsets.symmetric(horizontal: kPageGutter),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final (i, key) in keys.indexed) ...[
              // favorites' strip spacing
              if (i > 0) const SizedBox(width: 6),
              // single-purpose toggle-size pill (28 px, UI_PRINCIPLES
              // owner ruling); centred in a 44 row like favorites' strip
              SizedBox(
                height: 44,
                child: Center(
                  child: SearchPill(
                    label: singleFilterChipLabel(
                      state.filter[key]!,
                      state.selected[key] ?? const [],
                    ),
                    selected: !state.isFilterAtDefault(key),
                    icon: FLucideIcons.chevronDown,
                    // one chip = that one filter, not the whole menu
                    onTap: () => showSingleFilterSheet(context, key),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Top-right header action opening the filter menu (hidden without filters).
class SingleFilterHeaderAction extends ConsumerWidget {
  const SingleFilterHeaderAction({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(searchPageSingleProviderProvider);
    final keys = [
      for (final k in state.filterOrder)
        if (isUsableFilter(state.filter[k])) k,
    ];
    if (keys.isEmpty) return const SizedBox.shrink();
    final active = keys.where((k) => !state.isFilterAtDefault(k)).length;
    return FHeaderAction(
      icon: const Icon(FLucideIcons.slidersHorizontal),
      semanticsLabel: active == 0
          ? 'search.edit_filters'.i18n
          : 'search.filters_active'.i18n.fill({'count': '$active'}),
      onPress: () => showSingleFilterMenu(context),
    );
  }
}

// -- menu --------------------------------------------------------------------

double _tallSheet(BuildContext context) =>
    MediaQuery.sizeOf(context).height * 0.85;

/// Every filter inline in one tall bottom sheet; [focus] scrolls to that
/// filter. Staged draft; Apply commits all; Cancel / swipe / Back / scrim
/// discard.
Future<void> showSingleFilterMenu(BuildContext context, {String? focus}) =>
    showFSheet<void>(
      context: context,
      side: .btt,
      mainAxisMaxRatio: 0.9,
      builder: (context) => _FilterMenu(focus: focus),
    );

/// One filter (tapped chip): same section as in the menu, titled with the
/// filter, `Reset | Apply`. Fits its content; long search lists use the
/// tall sheet.
Future<void> showSingleFilterSheet(BuildContext context, String key) =>
    showFSheet<void>(
      context: context,
      side: .btt,
      mainAxisMaxRatio: 0.9,
      builder: (context) => _FilterMenu(only: key),
    );

class _FilterMenu extends HookConsumerWidget {
  const _FilterMenu({this.focus, this.only});

  final String? focus;

  /// one-filter sheet (chip tap) instead of the whole menu
  final String? only;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.theme;
    final state = ref.watch(searchPageSingleProviderProvider);
    final notifier = ref.read(searchPageSingleProviderProvider.notifier);
    final declared = [
      for (final k in state.filterOrder)
        if (isUsableFilter(state.filter[k])) k,
    ];
    // pin = layout preference: saved at once, not part of the staged draft
    final pins = useState(MiruSettings.getPinnedFilters(state.pkg));
    final keys = only != null
        ? [if (declared.contains(only)) only!]
        : _pinnedFirst(declared, pins.value);
    void togglePin(String key) {
      MiruSettings.togglePinnedFilter(state.pkg, key);
      pins.value = MiruSettings.getPinnedFilters(state.pkg);
    }

    final initial = useMemoized(
      () => {
        for (final k in keys) k: List<String>.from(state.selected[k] ?? []),
      },
    );
    final draft = useState(initial);
    final invalid = useState(<String>{});
    // bumped by Clear / Reset: re-creates that control (drops a range's
    // typed fields and error, a text field's content)
    final resets = useState(<String, int>{});
    final anchors = useMemoized(() => {for (final k in keys) k: GlobalKey()});

    useEffect(() {
      if (focus == null) return null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = anchors[focus]?.currentContext;
        if (ctx != null && ctx.mounted) {
          Scrollable.ensureVisible(ctx, alignment: 0);
        }
      });
      return null;
    }, const []);

    void set(String key, List<String> v) =>
        draft.value = {...draft.value, key: v};
    void reset(String key) {
      set(key, defaultFilterSelection(state.filter[key]!));
      invalid.value = {...invalid.value}..remove(key);
      resets.value = {...resets.value, key: (resets.value[key] ?? 0) + 1};
    }

    bool atDefault(String k) =>
        filterValueIsDefault(state.filter[k]!, draft.value[k] ?? const []);
    final active = keys.where((k) => !atDefault(k)).length;
    final belowMin = keys.any((k) {
      final view = ExtensionFilterView.from(state.filter[k]!);
      return (draft.value[k]?.length ?? 0) < filterMinOf(view);
    });
    final applyLabel = active == 0
        ? 'search.show_all_results'.i18n
        : searchPlural(
            'search.apply_filters',
            active,
          ).i18n.fill({'count': '$active'});

    Widget section(String key) {
      final filter = state.filter[key]!;
      final view = ExtensionFilterView.from(filter);
      final value = draft.value[key] ?? const <String>[];
      final count = value.length;
      final min = filterMinOf(view), max = filterMaxOf(view);
      final String? hint;
      if (min > 0 && count < min) {
        hint = 'search.pick_at_least'.i18n.fill({'count': '$min'});
      } else if (!isSingleFilter(view) &&
          max > 0 &&
          max < view.options.length &&
          view.kind == ExtensionFilter_Kind.multiSelect) {
        hint = 'search.pick_up_to_picked'.i18n.fill({
          'max': '$max',
          'count': '$count',
        });
      } else {
        hint = null;
      }
      // Reset when the default is a real value (range, preset select);
      // Clear when the default is "nothing"
      final resetsToValue = defaultFilterSelection(filter).isNotEmpty;
      final actionLabel = resetsToValue
          ? 'search.reset'.i18n
          : 'search.clear'.i18n;

      return Padding(
        key: anchors[key],
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // one-filter sheet: the sheet title already names it; keep
            // only the limit hint
            if (only != null) ...[
              if (hint != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    hint,
                    style: t.typography.body.xs.copyWith(
                      color: min > 0 && count < min
                          ? t.colors.destructive
                          : t.colors.mutedForeground,
                    ),
                  ),
                ),
            ] else
              // 44 tall so the action gets a full hit box; its slack replaces
              // the gap under the title. Row always there: no reflow.
              SizedBox(
                height: 44,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        view.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.tileGroupStyle.labelTextStyle.base,
                      ),
                    ),
                    // flexible: a long hint (locale, 1.3x text) ellipsizes instead
                    // of pushing Clear / pin off the row
                    if (hint != null)
                      Flexible(
                        child: Text(
                          hint,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.typography.body.xs.copyWith(
                            color: min > 0 && count < min
                                ? t.colors.destructive
                                : t.colors.mutedForeground,
                          ),
                        ),
                      ),
                    if (!atDefault(key))
                      FTappable(
                        semanticsLabel:
                            (resetsToValue
                                    ? 'search.reset_filter'
                                    : 'search.clear_filter')
                                .i18n
                                .fill({'name': view.title}),
                        onPress: () => reset(key),
                        child: SizedBox(
                          height: 44,
                          child: Padding(
                            padding: const EdgeInsetsDirectional.only(
                              start: 12,
                            ),
                            child: Align(
                              widthFactor: 1,
                              child: Text(
                                actionLabel,
                                style: t.typography.body.xs.copyWith(
                                  color: t.colors.mutedForeground,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    // pinned sections sit at the front of the menu
                    FButton.icon(
                      variant: .ghost,
                      semanticsLabel:
                          (pins.value.contains(key)
                                  ? 'search.unpin_filter'
                                  : 'search.pin_filter')
                              .i18n
                              .fill({'name': view.title}),
                      onPress: () => togglePin(key),
                      child: Icon(
                        pins.value.contains(key)
                            ? FLucideIcons.pinOff
                            : FLucideIcons.pin,
                        size: 16,
                        color: pins.value.contains(key)
                            ? t.colors.foreground
                            : t.colors.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
            KeyedSubtree(
              key: ValueKey('$key-${resets.value[key] ?? 0}'),
              child: _FilterControl(
                rowsOnly: only != null,
                filter: filter,
                view: view,
                value: value,
                onChanged: (v) => set(key, v),
                onValidity: (ok) => invalid.value = ok
                    ? ({...invalid.value}..remove(key))
                    : {...invalid.value, key},
              ),
            ),
          ],
        ),
      );
    }

    final one = only == null || keys.isEmpty
        ? null
        : ExtensionFilterView.from(state.filter[keys.first]!);
    // whole menu: tall sheet; one filter: fits its content (a long list is
    // already capped to ~5.5 rows with its own search bar)
    final tall = one == null;
    final oneResetLabel =
        one != null &&
            defaultFilterSelection(state.filter[keys.first]!).isNotEmpty
        ? 'search.reset'.i18n
        : 'search.clear'.i18n;

    final frame = _sheetFrame(
      context,
      fill: tall,
      title: one?.title ?? 'search.filters'.i18n,
      // menu: × (visible exit; Reset all in the footer). One filter: pin
      // at the upper right (owner's call); swipe / scrim / Back close it.
      headerAction: one == null
          ? FButton.icon(
              variant: .ghost,
              semanticsLabel: 'common.cancel'.i18n,
              onPress: () => Navigator.of(context).pop(),
              child: const Icon(FLucideIcons.x),
            )
          : FButton.icon(
              variant: .ghost,
              semanticsLabel:
                  (pins.value.contains(keys.first)
                          ? 'search.unpin_filter'
                          : 'search.pin_filter')
                      .i18n
                      .fill({'name': one.title}),
              onPress: () => togglePin(keys.first),
              child: Icon(
                pins.value.contains(keys.first)
                    ? FLucideIcons.pinOff
                    : FLucideIcons.pin,
                size: 16,
                color: pins.value.contains(keys.first)
                    ? t.colors.foreground
                    : t.colors.mutedForeground,
              ),
            ),
      body: ListView(
        shrinkWrap: !tall,
        padding: const EdgeInsets.only(bottom: 8),
        children: [for (final k in keys) section(k)],
      ),
      footer: Row(
        children: [
          // lower-left: Reset all (owner's call; Cancel is the header ×)
          Expanded(
            child: FButton(
              variant: .outline,
              onPress: active == 0
                  ? null
                  : () {
                      draft.value = {
                        for (final k in keys)
                          k: defaultFilterSelection(state.filter[k]!),
                      };
                      invalid.value = {};
                      resets.value = {
                        for (final k in keys) k: (resets.value[k] ?? 0) + 1,
                      };
                    },
              builder: _fitLabel,
              child: _oneLine(
                one == null ? 'search.reset_all'.i18n : oneResetLabel,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FButton(
              onPress: invalid.value.isEmpty && !belowMin
                  ? () {
                      Navigator.of(context).pop();
                      commitFilterSelection(notifier, {
                        ...state.selected,
                        ...draft.value,
                      });
                    }
                  : null,
              builder: _fitLabel,
              child: _oneLine(one == null ? applyLabel : 'search.apply'.i18n),
            ),
          ),
        ],
      ),
    );
    return tall ? SizedBox(height: _tallSheet(context), child: frame) : frame;
  }
}

/// FButton label slot as a Flexible: a long label (locale, 1.3x text)
/// ellipsizes instead of overflowing the button's row.
Widget _fitLabel(
  BuildContext context,
  FButtonStyle style,
  TextStyle textStyle,
  IconThemeData iconStyle,
  FCircularProgressStyle progressStyle,
  Widget? child,
) => Flexible(child: child ?? const SizedBox.shrink());

Text _oneLine(String text) =>
    Text(text, maxLines: 1, overflow: TextOverflow.ellipsis);

Widget _sheetFrame(
  BuildContext context, {
  bool fill = true,
  required String title,
  Widget? headerAction,
  required Widget body,
  required Widget footer,
}) {
  final t = context.theme;
  final colors = t.colors;
  return DecoratedBox(
    decoration: BoxDecoration(
      color: colors.background,
      border: Border(top: BorderSide(color: colors.border)),
      borderRadius: BorderRadius.vertical(top: t.style.borderRadius.lg.topLeft),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          kSearchSheetGutter,
          8,
          kSearchSheetGutter,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // grabber: drag hint only; Cancel is the real exit
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 44,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: t.typography.body.md.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  ?headerAction,
                ],
              ),
            ),
            if (fill) Expanded(child: body) else Flexible(child: body),
            const SizedBox(height: 16),
            footer,
          ],
        ),
      ),
    ),
  );
}

// -- controls ------------------------------------------------------------------

class _FilterControl extends StatelessWidget {
  const _FilterControl({
    this.rowsOnly = false,
    required this.filter,
    required this.view,
    required this.value,
    required this.onChanged,
    this.onValidity,
  });

  /// one-filter sheet: tile rows for every option filter
  final bool rowsOnly;
  final ExtensionFilter filter;
  final ExtensionFilterView view;
  final List<String> value;
  final ValueChanged<List<String>> onChanged;
  final ValueChanged<bool>? onValidity;

  List<String> _toggle(String key) {
    if (isSingleFilter(view)) return value.contains(key) ? [] : [key];
    if (value.contains(key)) return [...value]..remove(key);
    final max = filterMaxOf(view);
    if (max > 0 && value.length >= max) return value;
    return [...value, key];
  }

  @override
  Widget build(BuildContext context) {
    return switch (_controlFor(view, rowsOnly: rowsOnly)) {
      _Control.text => FTextField(
        control: FTextFieldControl.managed(
          initial: TextEditingValue(text: value.firstOrNull ?? ''),
          onChange: (v) =>
              onChanged([if (v.text.trim().isNotEmpty) v.text.trim()]),
        ),
        hint: view.hint.isEmpty ? view.title : view.hint,
        clearable: (v) => v.text.isNotEmpty,
        style: SearchDeltas.field,
      ),
      _Control.range => FilterRangePicker(
        range: filter.range,
        value: value,
        onChanged: onChanged,
        onValidity: onValidity,
      ),
      // short labels: the app's 28 px filter pill (old panel / favorites
      // tag size). Single-purpose toggle, so the 44 px floor does not apply
      // (UI_PRINCIPLES house ruling; WCAG 2.5.8 minimum is 24).
      _Control.toggles => Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final o in view.options)
            SearchPill(
              tag: true,
              label: o.label,
              selected: value.contains(o.key),
              onTap: () => onChanged(_toggle(o.key)),
            ),
        ],
      ),
      // single-select (any size) and long-label multi: forui tile rows,
      // 2 lines before truncating; > 30 options get a search bar on top
      _Control.rows => _TileRows(
        view: view,
        value: value,
        onToggle: (key) => onChanged(_toggle(key)),
      ),
      _Control.search => _MultiSearchField(
        view: view,
        value: value,
        onChanged: onChanged,
      ),
    };
  }
}

/// FSelectTileGroup rows; with more than [_kInlineMax] options a search bar
/// filters them in place and the list scrolls inside ~5.5 rows (the cut row
/// shows there is more). The value picked when the menu opened is listed
/// first.
/// Menu only: many multi-select options as the forui searchable field
/// (mockup D Tags): picked options sit in the field as removable tags, the
/// popover has a search box and the option list. The cap ([filterMaxOf]) holds.
class _MultiSearchField extends StatelessWidget {
  const _MultiSearchField({
    required this.view,
    required this.value,
    required this.onChanged,
  });

  final ExtensionFilterView view;
  final List<String> value;
  final ValueChanged<List<String>> onChanged;

  @override
  Widget build(BuildContext context) {
    Iterable<String> filter(String q) {
      final needle = q.trim().toLowerCase();
      return [
        for (final o in view.options)
          if (needle.isEmpty || o.label.toLowerCase().contains(needle)) o.key,
      ];
    }

    final max = filterMaxOf(view);
    // keyed by option key: FMultiSelect.search maps label -> value, so two
    // options sharing a label (real sources do this) lose a key and its
    // content builder null-crashes
    final labels = {for (final o in view.options) o.key: o.label};
    return FMultiSelect<String>.searchBuilder(
      format: (key) => Text(labels[key] ?? key),
      filter: filter,
      contentBuilder: (context, _, keys) => [
        for (final key in keys)
          .item<String>(title: Text(labels[key] ?? key), value: key),
      ],
      hint: Text('search.any'.i18n),
      clearable: true,
      control: FMultiValueControl.lifted(
        value: value.toSet(),
        onChange: (next) {
          if (max > 0 && next.length > max) return;
          onChanged([
            for (final o in view.options)
              if (next.contains(o.key)) o.key,
          ]);
        },
      ),
    );
  }
}

class _TileRows extends HookWidget {
  const _TileRows({
    required this.view,
    required this.value,
    required this.onToggle,
  });

  final ExtensionFilterView view;
  final List<String> value;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final long = view.options.length > _kInlineMax;
    final search = useTextEditingController();
    final query = useValueListenable(search).text.trim().toLowerCase();
    final pinned = useMemoized(() => value.toSet());
    bool match(ExtensionFilterOptionEntry o) =>
        query.isEmpty || o.label.toLowerCase().contains(query);
    final rows = [
      for (final o in view.options)
        if (pinned.contains(o.key) && match(o)) o,
      for (final o in view.options)
        if (!pinned.contains(o.key) && match(o)) o,
    ];

    final group = FSelectTileGroup<String>.builder(
      maxHeight: long ? 280 : double.infinity,
      count: rows.length,
      control: FMultiValueControl.lifted(
        value: value.toSet(),
        onChange: (next) {
          final changed = next
              .difference(value.toSet())
              .union(value.toSet().difference(next));
          if (changed.isNotEmpty) onToggle(changed.first);
        },
      ),
      tileBuilder: (context, i) => i < rows.length
          ? FSelectTile<String>(
              style: .delta(contentStyle: .delta(titleMaxLines: () => 2)),
              title: Text(rows[i].label),
              value: rows[i].key,
            )
          : null,
    );
    if (!long) return group;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FTextField(
          control: FTextFieldControl.managed(controller: search),
          hint: 'search.search_options'.i18n.fill({
            'count': '${view.options.length}',
          }),
          clearable: (v) => v.text.isNotEmpty,
          style: SearchDeltas.field,
          prefixBuilder: (context, style, variants) => Padding(
            padding: const EdgeInsetsDirectional.only(start: 12, end: 8),
            child: Icon(
              FLucideIcons.search,
              size: 18,
              color: t.colors.mutedForeground,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          value.isEmpty
              ? 'search.options_count'.i18n.fill({
                  'count': '${view.options.length}',
                })
              : 'search.selected_of'.i18n.fill({
                  'selected': '${value.length}',
                  'count': '${view.options.length}',
                }),
          style: t.typography.body.xs.copyWith(color: t.colors.mutedForeground),
        ),
        const SizedBox(height: 8),
        if (rows.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              'search.no_option_match'.i18n.fill({'query': search.text}),
              textAlign: TextAlign.center,
              style: t.typography.body.xs.copyWith(
                color: t.colors.mutedForeground,
              ),
            ),
          )
        else
          group,
      ],
    );
  }
}

/// RangeFilter: From/To whole-number fields + a range slider on the
/// extension's int32 bounds. Invalid input (not a whole number, out of
/// bounds, From > To) shows under the fields, is never emitted, and keeps
/// Apply disabled. Slider linear for spans <= 100, sqrt beyond (long count
/// ranges like episodes 1-500 would crush typical values into 3 %).
class FilterRangePicker extends HookWidget {
  const FilterRangePicker({
    super.key,
    required this.range,
    required this.value,
    required this.onChanged,
    this.onValidity,
  });

  final RangeFilter range;
  final List<String> value;
  final ValueChanged<List<String>> onChanged;
  final ValueChanged<bool>? onValidity;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final min = range.min, max = range.max;
    final lo = value.length == 2
        ? int.tryParse(value[0]) ?? range.defaultMin
        : range.defaultMin;
    final hi = value.length == 2
        ? int.tryParse(value[1]) ?? range.defaultMax
        : range.defaultMax;
    final fromC = useTextEditingController(text: '$lo');
    final toC = useTextEditingController(text: '$hi');
    final error = useState<String?>(null);
    final span = max - min;
    final sqrtScale = span > 100;
    double toT(int v) {
      final x = span <= 0 ? 0.0 : ((v - min) / span).clamp(0.0, 1.0);
      return sqrtScale ? math.sqrt(x) : x;
    }

    int fromT(double x) => min + ((sqrtScale ? x * x : x) * span).round();

    // slider / Reset moved the value: refresh the fields
    useEffect(() {
      if (int.tryParse(fromC.text.trim()) != lo) fromC.text = '$lo';
      if (int.tryParse(toC.text.trim()) != hi) toC.text = '$hi';
      return null;
    }, [lo, hi]);

    void validate() {
      final a = int.tryParse(fromC.text.trim());
      final b = int.tryParse(toC.text.trim());
      final String? e;
      if (a == null || b == null) {
        e = 'search.range_whole_numbers'.i18n;
      } else if (a < min || b > max) {
        e = 'search.range_between'.i18n.fill({'min': '$min', 'max': '$max'});
      } else if (a > b) {
        e = 'search.range_order'.i18n;
      } else {
        e = null;
      }
      error.value = e;
      onValidity?.call(e == null);
      if (e == null) {
        onChanged(['$a', '$b']);
      } else {
        // keep the error line above the sheet's sticky footer
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!context.mounted) return;
          Scrollable.ensureVisible(
            context,
            alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
          );
        });
      }
    }

    final digits = FilteringTextInputFormatter.allow(
      RegExp(min < 0 ? r'^-?\d*' : r'\d*'),
    );
    Widget field(String label, TextEditingController c) => FTextField(
      control: FTextFieldControl.managed(
        controller: c,
        onChange: (_) => validate(),
      ),
      label: Text(label),
      keyboardType: TextInputType.numberWithOptions(signed: min < 0),
      inputFormatters: [digits],
      textInputAction: TextInputAction.done,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(child: field('search.range_from'.i18n, fromC)),
            const SizedBox(width: 8),
            Expanded(child: field('search.range_to'.i18n, toC)),
          ],
        ),
        if (error.value != null) ...[
          const SizedBox(height: 8),
          Text(
            error.value!,
            style: t.typography.body.xs.copyWith(color: t.colors.destructive),
          ),
        ],
        const SizedBox(height: 16),
        if (span > 0)
          FSlider(
            control: FSliderControl.liftedContinuousRange(
              value: FSliderValue(min: toT(lo), max: toT(hi)),
              stepPercentage: math.min(1, 1 / span),
              onChange: (v) {
                error.value = null;
                onValidity?.call(true);
                onChanged(['${fromT(v.min)}', '${fromT(v.max)}']);
              },
            ),
          ),
        Text(
          lo == range.defaultMin && hi == range.defaultMax
              ? 'search.default_range'.i18n.fill({
                  'from': '${range.defaultMin}',
                  'to': '${range.defaultMax}',
                })
              : '$lo – $hi',
          style: t.typography.body.xs.copyWith(color: t.colors.mutedForeground),
        ),
      ],
    );
  }
}
