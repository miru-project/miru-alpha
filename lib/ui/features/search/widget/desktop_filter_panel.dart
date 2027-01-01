import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart';
import 'package:miru_alpha/provider/search/search_page_single_provider.dart';
import 'package:miru_alpha/ui/features/search/extension_filter_view.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Open filter menus (select popovers) inside the desktop overlay. The
/// overlay's global Esc handler yields while > 0 so Esc closes the menu, not
/// the whole panel.
final desktopFilterMenusOpen = ValueNotifier<int>(0);

/// Up to this many options render as toggle buttons; more become a
/// searchable select (a 240-tag wall of chips is unscannable).
const kFilterChipLimit = 12;

/// Desktop single-source filters: one form row per filter — label column,
/// control, per-row reset. Every row is visible at once (no accordion, no
/// pin); edits are a staged draft the overlay's Apply publishes.
class DesktopFilterPanel extends ConsumerWidget {
  const DesktopFilterPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(searchPageSingleProviderProvider);
    final notifier = ref.read(searchPageSingleProviderProvider.notifier);
    final typography = context.theme.typography;
    final colors = context.theme.colors;

    final keys = [
      for (final key in state.filterOrder)
        if (state.filter[key] != null) key,
    ];
    if (keys.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          spacing: 6,
          children: [
            Icon(
              FLucideIcons.slidersHorizontal,
              size: 20,
              color: colors.mutedForeground,
            ),
            Text(
              'extension.no_filter'.i18n,
              style: typography.body.sm.copyWith(color: colors.mutedForeground),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, key) in keys.indexed) ...[
          // Row padding is the rhythm; the divider adds none of its own.
          if (i > 0)
            const FDivider(style: .delta(padding: .value(EdgeInsets.zero))),
          _FilterRow(
            key: ValueKey('filter-row-$key'),
            filterKey: key,
            filter: state.filter[key]!,
            value: state.selected[key] ?? const [],
            notifier: notifier,
          ),
        ],
      ],
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({
    super.key,
    required this.filterKey,
    required this.filter,
    required this.value,
    required this.notifier,
  });

  final String filterKey;
  final ExtensionFilter filter;
  final List<String> value;
  final SearchPageSingleProvider notifier;

  /// Label column width: fits two-word titles; long ones wrap.
  static const double _labelWidth = 136;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final colors = context.theme.colors;
    final view = ExtensionFilterView.from(filter);
    final isDefault = filterValueIsDefault(filter, value);

    final Widget control = switch (filter.whichKind()) {
      ExtensionFilter_Kind.range => _RangeControl(
        filter: filter.range,
        value: value,
        onChange: (from, to) => notifier.setRangeFilter(filterKey, from, to),
      ),
      ExtensionFilter_Kind.text => FilterTextControl(
        hint: view.hint,
        value: value.isEmpty ? '' : value.first,
        onChange: (v) => notifier.setTextFilter(filterKey, v),
      ),
      ExtensionFilter_Kind.select => _ChoiceControl(
        options: view.options,
        selected: value,
        multi: false,
        // No declared default: the choice is optional, so it can be
        // cleared (re-tap / select clear) back to "any".
        optional: filter.select.default_2.isEmpty,
        onChange: (next) => next.isEmpty
            ? notifier.clearFilterValue(filterKey)
            : notifier.setFilterValue(filterKey, next),
      ),
      ExtensionFilter_Kind.multiSelect => _ChoiceControl(
        options: view.options,
        selected: value,
        multi: true,
        optional: view.min == 0,
        max: view.max > 0 ? view.max : null,
        onChange: (next) => notifier.setFilterValue(filterKey, next),
      ),
      ExtensionFilter_Kind.notSet => const SizedBox.shrink(),
    };

    final multiCount =
        filter.whichKind() == ExtensionFilter_Kind.multiSelect &&
            value.isNotEmpty
        ? value.length
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: _labelWidth,
            child: Padding(
              // Baseline-ish with a 32px (sm) control's text.
              padding: const EdgeInsets.only(top: 7),
              child: Row(
                spacing: 6,
                children: [
                  Flexible(
                    child: Text(
                      view.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: typography.body.sm.copyWith(
                        fontWeight: FontWeight.w500,
                        color: colors.foreground,
                      ),
                    ),
                  ),
                  if (multiCount != null)
                    FBadge(variant: .secondary, child: Text('$multiCount')),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: control),
          const SizedBox(width: 8),
          // Reserved slot: the reset appears without moving the control
          // (U-35); hidden at default.
          SizedBox(
            width: 32,
            height: 32,
            child: isDefault
                ? null
                : FTooltip(
                    tipBuilder: (context, _) =>
                        Text('search.filter_reset_row'.i18n),
                    child: FButton.icon(
                      variant: .ghost,
                      size: .sm,
                      semanticsLabel: 'search.filter_reset_row'.i18n,
                      onPress: () => notifier.resetFilterToDefault(filterKey),
                      child: const Icon(FLucideIcons.rotateCcw),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Select / multi-select: toggle buttons up to [kFilterChipLimit] options,
/// a searchable forui select above it.
class _ChoiceControl extends StatelessWidget {
  const _ChoiceControl({
    required this.options,
    required this.selected,
    required this.multi,
    required this.optional,
    required this.onChange,
    this.max,
  });

  final List<ExtensionFilterOptionEntry> options;
  final List<String> selected;
  final bool multi;
  final bool optional;
  final int? max;
  final ValueChanged<List<String>> onChange;

  /// Stable order: options arrive as a protobuf map from the Go core, whose
  /// iteration order differs between fetches — chips jumped around.
  List<ExtensionFilterOptionEntry> get _sorted => [...options]
    ..sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));

  @override
  Widget build(BuildContext context) {
    final options = _sorted;
    if (options.length > kFilterChipLimit) {
      return multi ? _multiSelect(context) : _singleSelect(context);
    }
    final atMax = multi && max != null && selected.length >= max!;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final o in options)
          FilterToggleButton(
            label: o.label,
            selected: selected.contains(o.key),
            // At the cap, unselected options are disabled (not silently
            // ignored); selected ones stay removable.
            enabled: !atMax || selected.contains(o.key),
            onPress: () => onChange(_toggled(o.key)),
          ),
        if (atMax)
          Padding(
            padding: const EdgeInsets.only(left: 2, top: 7),
            child: Text(
              'search.filter_max'.i18n.replaceAll('{max}', '$max'),
              style: context.theme.typography.body.xs.copyWith(
                color: context.theme.colors.mutedForeground,
              ),
            ),
          ),
      ],
    );
  }

  List<String> _toggled(String key) {
    final on = selected.contains(key);
    if (!multi) {
      if (on) return optional ? const [] : selected;
      return [key];
    }
    return on ? [...selected.where((e) => e != key)] : [...selected, key];
  }

  /// Labels by option key. Built from keys, not labels: sources ship
  /// duplicate labels, and forui's `.search(items)` inverts a label map
  /// (duplicates drop keys → null-check crash on open).
  Map<String, String> get _labels => {for (final o in options) o.key: o.label};

  Iterable<String> _filter(String query) {
    final q = query.trim().toLowerCase();
    return [
      for (final o in _sorted)
        if (q.isEmpty || o.label.toLowerCase().contains(q)) o.key,
    ];
  }

  List<FSelectItemMixin> _items(Iterable<String> keys) {
    final labels = _labels;
    return [
      for (final k in keys)
        FSelectItem<String>(title: Text(labels[k] ?? k), value: k),
    ];
  }

  FPopoverControl get _popover => .managed(
    onChange: (shown) => desktopFilterMenusOpen.value = shown
        ? desktopFilterMenusOpen.value + 1
        : (desktopFilterMenusOpen.value - 1).clamp(0, 1 << 20),
  );

  Widget _singleSelect(BuildContext context) => FSelect<String>.searchBuilder(
    format: (k) => _labels[k] ?? k,
    filter: _filter,
    contentBuilder: (context, _, keys) => _items(keys),
    control: .lifted(
      value: selected.isEmpty ? null : selected.first,
      onChange: (v) => onChange(v == null ? const [] : [v]),
    ),
    popoverControl: _popover,
    size: .sm,
    hint: 'search.filter_any'.i18n,
    clearable: optional,
  );

  Widget _multiSelect(BuildContext context) =>
      FMultiSelect<String>.searchBuilder(
        format: (k) => Text(_labels[k] ?? k),
        filter: _filter,
        contentBuilder: (context, _, keys) => _items(keys),
        control: .lifted(
          value: selected.toSet(),
          onChange: (v) {
            // Lifted control: enforce the cap here (forui's max lives on
            // the managed control only).
            if (max != null && v.length > max!) return;
            onChange([
              ...selected.where(v.contains),
              ...v.where((e) => !selected.contains(e)),
            ]);
          },
        ),
        popoverControl: _popover,
        size: .sm,
        hint: Text('search.filter_any'.i18n),
        clearable: optional,
      );
}

/// One option as a forui button: outline at rest, secondary fill + check
/// when on (state never by colour alone, U-21). Shared by the filter rows
/// and the all-sources type row.
class FilterToggleButton extends StatelessWidget {
  const FilterToggleButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onPress,
    this.enabled = true,
    this.icon,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onPress;

  /// Shown at rest; the check replaces it when selected.
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: FButton(
      size: .sm,
      // Hug the label: a toggle is a chip, not a full-width action.
      mainAxisSize: .min,
      variant: selected ? .secondary : .outline,
      onPress: enabled ? onPress : null,
      prefix: selected
          ? const Icon(FLucideIcons.check)
          : (icon == null ? null : Icon(icon)),
      child: Text(label),
    ),
  );
}

/// Range: a forui two-thumb slider over the integer bounds, with the
/// committed pair echoed beside it ("2000 – 2025").
class _RangeControl extends StatelessWidget {
  const _RangeControl({
    required this.filter,
    required this.value,
    required this.onChange,
  });

  final RangeFilter filter;
  final List<String> value;
  final void Function(int from, int to) onChange;

  @override
  Widget build(BuildContext context) {
    final lo = filter.min;
    final hi = filter.max;
    final span = (hi - lo).toDouble();
    if (span <= 0) return const SizedBox.shrink();
    final from = value.isNotEmpty
        ? int.tryParse(value[0]) ?? filter.defaultMin
        : filter.defaultMin;
    final to = value.length > 1
        ? int.tryParse(value[1]) ?? filter.defaultMax
        : filter.defaultMax;
    double frac(int v) => ((v - lo) / span).clamp(0.0, 1.0);
    int unfrac(double f) => (lo + f * span).round();

    return Row(
      children: [
        Expanded(
          // Track centred on the 32px control line, like the label beside
          // it (the slider lays its track at the top of a taller box).
          child: SizedBox(
            height: 32,
            child: Center(
              child: FSlider(
                control: .liftedContinuousRange(
                  value: FSliderValue(min: frac(from), max: frac(to)),
                  stepPercentage: 1 / span,
                  onChange: (v) => onChange(unfrac(v.min), unfrac(v.max)),
                ),
                tooltipBuilder: (_, f) => Text('${unfrac(f)}'),
                semanticValueFormatterCallback: (f) => '${unfrac(f)}',
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 112,
          child: Text(
            '$from – $to',
            maxLines: 1,
            softWrap: false,
            textAlign: TextAlign.right,
            style: context.theme.typography.body.sm.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

/// Free text: an sm forui field, staged on every keystroke (no
/// commit-on-Enter trap — Apply always sees what is typed).
class FilterTextControl extends HookWidget {
  const FilterTextControl({
    super.key,
    required this.hint,
    required this.value,
    required this.onChange,
    this.autofocus = false,
  });

  final bool autofocus;
  final String hint;
  final String value;
  final ValueChanged<String> onChange;

  @override
  Widget build(BuildContext context) {
    final controller = useTextEditingController(text: value);
    useEffect(() {
      // External resets (row / Reset all) re-sync; typing leaves it alone.
      if (controller.text.trim() != value) controller.text = value;
      return null;
    }, [value]);
    return FTextField(
      size: .sm,
      autofocus: autofocus,
      control: .managed(
        controller: controller,
        onChange: (v) => onChange(v.text),
      ),
      hint: hint.isEmpty ? null : hint,
      clearable: (v) => v.text.isNotEmpty,
    );
  }
}
