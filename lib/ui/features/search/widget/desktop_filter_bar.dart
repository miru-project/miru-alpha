import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart';
import 'package:miru_alpha/provider/search/search_page_provider.dart';
import 'package:miru_alpha/provider/search/search_page_single_provider.dart';
import 'package:miru_alpha/ui/features/search/extension_filter_view.dart';
import 'package:miru_alpha/ui/features/search/widget/desktop_filter_panel.dart';
import 'package:miru_alpha/ui/features/search/widget/single_filter_bar.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Quiet time before a multi-step edit (ticks, slider, typing) refetches.
@visibleForTesting
const kFilterApplyDelay = Duration(milliseconds: 500);

/// Desktop `/search/single` filters: one dropdown button per filter, in the
/// extension's order, each showing its current value. Edits apply on their
/// own; "Reset all" shows once a filter is off its default. Nothing when the
/// extension declares no filters.
class DesktopFilterBar extends ConsumerWidget {
  const DesktopFilterBar({super.key, this.padding = EdgeInsets.zero});

  /// Around the bar; dropped with it when there are no filters.
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(searchPageSingleProviderProvider);
    final keys = [
      for (final k in state.filterOrder)
        if (isUsableFilter(state.filter[k])) k,
    ];
    if (keys.isEmpty) return const SizedBox.shrink();
    final anySet = keys.any((k) => !state.isFilterAtDefault(k));

    return Padding(
      padding: padding,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final k in keys)
            _FilterButton(key: ValueKey('${state.pkg}/$k'), filterKey: k),
          if (anySet)
            FButton(
              variant: .ghost,
              size: .sm,
              mainAxisSize: .min,
              prefix: const Icon(FLucideIcons.rotateCcw),
              onPress: () => commitFilterSelection(
                ref.read(searchPageSingleProviderProvider.notifier),
                {
                  ...state.selected,
                  for (final k in keys)
                    k: defaultFilterSelection(state.filter[k]!),
                },
              ),
              child: Text('search.filters_reset_all'.i18n),
            ),
        ],
      ),
    );
  }
}

/// Current value in words; null = nothing picked. A range at its default is
/// "nothing picked"; a select's declared default is a real value ("All").
@visibleForTesting
String? desktopFilterValue(ExtensionFilter filter, List<String> value) {
  if (value.isEmpty) return null;
  final view = ExtensionFilterView.from(filter);
  switch (view.kind) {
    case ExtensionFilter_Kind.text:
      return value.first;
    case ExtensionFilter_Kind.range:
      if (value.length != 2 || filterValueIsDefault(filter, value)) return null;
      return '${value[0]} – ${value[1]}';
    default:
      final labels = [
        for (final o in view.options)
          if (value.contains(o.key)) o.label,
      ];
      if (labels.isEmpty) return null;
      final more = labels.length - 1;
      return more > 0 ? '${labels.first} +$more' : labels.first;
  }
}

class _FilterButton extends HookConsumerWidget {
  const _FilterButton({super.key, required this.filterKey});

  final String filterKey;

  static const double _popoverWidth = 288;
  static const double _labelMaxWidth = 240;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(searchPageSingleProviderProvider);
    final filter = state.filter[filterKey]!;
    final view = ExtensionFilterView.from(filter);

    // uncommitted edit; null = showing the committed value
    final draft = useState<List<String>?>(null);
    final timer = useRef<Timer?>(null);
    useEffect(
      () =>
          () => timer.value?.cancel(),
      const [],
    );
    final value = draft.value ?? state.selected[filterKey] ?? const <String>[];
    final min = filterMinOf(view);

    void flush() {
      timer.value?.cancel();
      timer.value = null;
      final next = draft.value;
      if (next == null) return;
      draft.value = null;
      // below the minimum: the source would reject it, keep the last value
      if (next.length < min) return;
      commitFilterSelection(
        ref.read(searchPageSingleProviderProvider.notifier),
        {
          ...ref.read(searchPageSingleProviderProvider).selected,
          filterKey: next,
        },
      );
    }

    void edit(List<String> next, {bool now = false}) {
      draft.value = next;
      timer.value?.cancel();
      if (now) return flush();
      if (next.length < min) return;
      timer.value = Timer(kFilterApplyDelay, flush);
    }

    final shown = desktopFilterValue(filter, value);
    final isSet =
        !filterValueIsDefault(filter, value) &&
        !(view.kind == ExtensionFilter_Kind.range && value.isEmpty);

    return FPopover(
      control: .managed(
        onChange: (open) {
          if (!open) flush();
        },
      ),
      popoverAnchor: Alignment.topLeft,
      childAnchor: Alignment.bottomLeft,
      autofocus: true,
      semanticsLabel: view.title,
      popoverBuilder: (context, controller) => _CloseWithOverlay(
        onOpen: () {
          flush();
          controller.hide();
        },
        child: SizedBox(
          width: _popoverWidth,
          child: _FilterEditor(
            filter: filter,
            view: view,
            value: value,
            onChanged: (next) {
              if (isSingleFilter(view) &&
                  view.kind != ExtensionFilter_Kind.range &&
                  view.kind != ExtensionFilter_Kind.text) {
                edit(next, now: true);
                controller.hide();
              } else {
                edit(next);
              }
            },
            onReset: isSet
                ? () => edit(defaultFilterSelection(filter), now: true)
                : null,
          ),
        ),
      ),
      builder: (context, controller, _) => FButton(
        variant: isSet ? .primary : .outline,
        size: .sm,
        mainAxisSize: .min,
        onPress: controller.toggle,
        semanticsLabel: shown == null ? view.title : '${view.title}: $shown',
        suffix: const Icon(FLucideIcons.chevronDown),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _labelMaxWidth),
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: shown == null ? view.title : '${view.title}: '),
                if (shown != null)
                  TextSpan(
                    text: shown,
                    style: isSet
                        ? const TextStyle(fontWeight: FontWeight.w600)
                        : null,
                  ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}

/// Ctrl+K over an open menu: the search panel stages the same filters, so the
/// menu hands its edit over and closes.
class _CloseWithOverlay extends ConsumerWidget {
  const _CloseWithOverlay({required this.onOpen, required this.child});

  final VoidCallback onOpen;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(searchPageProvider.select((s) => s.open), (_, open) {
      if (open) onOpen();
    });
    return child;
  }
}

class _FilterEditor extends HookWidget {
  const _FilterEditor({
    required this.filter,
    required this.view,
    required this.value,
    required this.onChanged,
    required this.onReset,
  });

  final ExtensionFilter filter;
  final ExtensionFilterView view;
  final List<String> value;
  final ValueChanged<List<String>> onChanged;

  /// Null at the default.
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    // new key on Reset: drops a range's typed text and error
    final resets = useState(0);
    final reset = FButton(
      variant: .ghost,
      size: .sm,
      mainAxisSize: .min,
      onPress: onReset == null
          ? null
          : () {
              resets.value++;
              onReset!();
            },
      child: Text(
        defaultFilterSelection(filter).isEmpty
            ? 'search.clear'.i18n
            : 'search.reset'.i18n,
      ),
    );
    return switch (view.kind) {
      ExtensionFilter_Kind.range => Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            FilterRangePicker(
              key: ValueKey(resets.value),
              range: filter.range,
              value: value,
              onChanged: onChanged,
            ),
            Align(alignment: Alignment.centerRight, child: reset),
          ],
        ),
      ),
      ExtensionFilter_Kind.text => Padding(
        padding: const EdgeInsets.all(12),
        child: FilterTextControl(
          hint: view.hint.isEmpty ? view.title : view.hint,
          value: value.firstOrNull ?? '',
          autofocus: true,
          onChange: (v) => onChanged([if (v.trim().isNotEmpty) v.trim()]),
        ),
      ),
      _ => _OptionList(
        view: view,
        value: value,
        onChanged: onChanged,
        reset: isSingleFilter(view) ? null : reset,
      ),
    };
  }
}

/// Options as forui items, a check on the picked ones; a search field on top
/// once there are more than [kFilterChipLimit].
class _OptionList extends HookWidget {
  const _OptionList({
    required this.view,
    required this.value,
    required this.onChanged,
    required this.reset,
  });

  final ExtensionFilterView view;
  final List<String> value;
  final ValueChanged<List<String>> onChanged;
  final Widget? reset;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final single = isSingleFilter(view);
    final long = view.options.length > kFilterChipLimit;
    final search = useTextEditingController();
    final query = useValueListenable(search).text.trim().toLowerCase();
    final options = useMemoized(
      // proto map order differs between fetches: sort by label
      () => [
        ...view.options,
      ]..sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase())),
      [view.options.map((o) => o.key).join('\n')],
    );
    final rows = [
      for (final o in options)
        if (query.isEmpty || o.label.toLowerCase().contains(query)) o,
    ];

    final max = filterMaxOf(view), min = filterMinOf(view);
    final atMax = !single && max > 0 && value.length >= max;
    final belowMin = value.length < min;
    final hint = belowMin
        ? 'search.pick_at_least'.i18n.fill({'count': '$min'})
        : !single && max > 0 && max < options.length
        ? 'search.pick_up_to_picked'.i18n.fill({
            'max': '$max',
            'count': '${value.length}',
          })
        : null;

    void toggle(String key) {
      final on = value.contains(key);
      if (!single) {
        return onChanged(
          on ? [...value.where((k) => k != key)] : [...value, key],
        );
      }
      // a re-pick clears an optional choice, else keeps it
      onChanged(on && view.defaultSelect.isEmpty ? const [] : [key]);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (long)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
            child: FTextField(
              size: .sm,
              autofocus: true,
              control: .managed(controller: search),
              hint: 'search.search_options'.i18n.fill({
                'count': '${options.length}',
              }),
              clearable: (v) => v.text.isNotEmpty,
            ),
          ),
        if (rows.isEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'search.no_option_match'.i18n.fill({'query': search.text.trim()}),
              textAlign: TextAlign.center,
              style: t.typography.body.sm.copyWith(
                color: t.colors.mutedForeground,
              ),
            ),
          )
        else
          FItemGroup.builder(
            maxHeight: 320,
            count: rows.length,
            itemBuilder: (context, i) {
              if (i >= rows.length) return null;
              final o = rows[i];
              final on = value.contains(o.key);
              return FItem(
                key: ValueKey(o.key),
                selected: on,
                semanticsChecked: on,
                semanticsInMutuallyExclusiveGroup: single,
                enabled: on || !atMax,
                title: Text(o.label),
                suffix: on ? const Icon(FLucideIcons.check) : null,
                onPress: () => toggle(o.key),
              );
            },
          ),
        if (reset != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    hint ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.typography.body.xs.copyWith(
                      color: belowMin
                          ? t.colors.destructive
                          : t.colors.mutedForeground,
                    ),
                  ),
                ),
                reset!,
              ],
            ),
          ),
      ],
    );
  }
}
