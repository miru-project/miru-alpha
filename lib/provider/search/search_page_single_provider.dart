import 'package:flutter/foundation.dart';

import 'dart:async';

import 'package:miru_alpha/miru_core/network.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart'
    as pb;
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/utils/core/log.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/ui/features/search/extension_filter_view.dart';

part 'search_page_single_provider.g.dart';

/// Immutable snapshot describing the `/search/single` page's working state.
///
/// Holds the current keyword, the pagination cursor, the extension-declared
/// filter catalogue ([filter]/[filterOrder]), the in-progress selection
/// ([selected]) and the last [appliedFilter] actually used to fetch results.
/// The grid accumulates paged results in [result].
class SingleSearchPageState {
  final String query;
  final int page;
  bool isLoading;
  final List<ExtensionListItem> result;
  final Map<String, ExtensionFilter> filter;
  final List<String> filterOrder; // Stable order of filters
  final bool isUpdateFilter;
  final Map<String, List<String>>
  selected; // Keyed by filter key, values are option keys
  final proto.FilterSelection? appliedFilter;
  final String pkg;

  SingleSearchPageState({
    this.query = '',
    this.page = 1,
    this.isLoading = false,
    this.result = const [],
    this.filter = const {},
    this.filterOrder = const [],
    this.isUpdateFilter = false,
    this.selected = const {},
    this.appliedFilter,
    this.pkg = '',
  });

  SingleSearchPageState copyWith({
    String? query,
    int? page,
    bool? isLoading,
    List<ExtensionListItem>? result,
    Map<String, ExtensionFilter>? filter,
    List<String>? filterOrder,
    bool? isUpdateFilter,
    Map<String, List<String>>? selected,
    proto.FilterSelection? appliedFilter,
    String? pkg,
  }) {
    return SingleSearchPageState(
      query: query ?? this.query,
      page: page ?? this.page,
      isLoading: isLoading ?? this.isLoading,
      result: result ?? this.result,
      filter: filter ?? this.filter,
      filterOrder: filterOrder ?? this.filterOrder,
      isUpdateFilter: isUpdateFilter ?? this.isUpdateFilter,
      selected: selected ?? this.selected,
      appliedFilter: appliedFilter ?? this.appliedFilter,
      pkg: pkg ?? this.pkg,
    );
  }

  /// Whether [key] still holds its extension-declared default (order of a
  /// multi-select ignored). A filter the user moved off its default is
  /// "set" in the chip row.
  bool isFilterAtDefault(String key) {
    final f = filter[key];
    if (f == null) return true;
    return filterValueIsDefault(f, selected[key] ?? const <String>[]);
  }

  /// Flattened wire format of the current selection: single-select keys map to
  /// one value, multi/range keys to a list. Rows with no selection send an
  /// empty string so the extension keeps their filter untouched.
  Map<String, dynamic> get filterSelectionMap {
    final Map<String, dynamic> selection = {};
    for (final key in filterOrder) {
      final extFilter = filter[key];
      if (extFilter == null) continue;
      final optionKeys = selected[key];

      if (optionKeys == null || optionKeys.isEmpty) {
        selection[key] = "";
        continue;
      }

      final view = ExtensionFilterView.from(extFilter);
      if (view.isSingleSelect || view.max == 1) {
        selection[key] = optionKeys.first;
      } else {
        selection[key] = optionKeys;
      }
    }
    return selection;
  }

  /// Protobuf [proto.FilterSelection] derived from the currently [selected]
  /// option keys, ready to send to the extension endpoint.
  proto.FilterSelection get filterSelection {
    final s = proto.FilterSelection();
    for (final key in filterOrder) {
      final optionKeys = selected[key];
      if (optionKeys == null || optionKeys.isEmpty) continue;
      s.selections[key] = (proto.FilterSelectionValue()
        ..values.addAll(optionKeys));
    }
    return s;
  }
}

/// Returns the default selection for a raw filter, covering all four filter
/// kinds: the pre-selected option for selects, the default list for
/// multi-selects, the [defaultMin, defaultMax] pair for ranges, and the
/// default string for text filters.
List<String> defaultFilterSelection(ExtensionFilter filter) {
  switch (filter.whichKind()) {
    case pb.ExtensionFilter_Kind.select:
      final d = filter.select.default_2;
      return d.isEmpty ? [] : [d];
    case pb.ExtensionFilter_Kind.multiSelect:
      return List.from(filter.multiSelect.default_4);
    case pb.ExtensionFilter_Kind.range:
      return [
        filter.range.defaultMin.toString(),
        filter.range.defaultMax.toString(),
      ];
    case pb.ExtensionFilter_Kind.text:
      final d = filter.text.default_2;
      return d.isEmpty ? [] : [d];
    case pb.ExtensionFilter_Kind.notSet:
      return const [];
  }
}

/// Whether [value] equals [filter]'s declared default: ranges compare in
/// order (`[from, to]`), option lists as sets.
bool filterValueIsDefault(ExtensionFilter filter, List<String> value) {
  final def = defaultFilterSelection(filter);
  if (filter.whichKind() == pb.ExtensionFilter_Kind.range) {
    return listEquals(value, def);
  }
  return value.length == def.length && value.toSet().containsAll(def);
}

/// Per-extension search provider backing the `/search/single` page.
///
/// Unlike the cross-extension [SearchPageProvider], it is scoped to one
/// installed extension ([SingleSearchPageState.pkg]) and carries that
/// extension's own filter catalogue. Pages increment [SingleSearchPageState.page]
// as the grid is scrolled; only the committed [SingleSearchPageState.appliedFilter]
/// is sent to the extension when fetching results.
// keepAlive, deliberately: the filter dialog commits AFTER popping, so its
// provider must survive the dialog's removal from the tree. As autoDispose,
// Riverpod cancelled the state when the panel's listener went away and the
// post-pop commit was dropped on a cancelled container (measured: appliedFilter
// stayed null after Done). The only cost is one state object per extension
// search session, released by the next `setPkg`/`clearResult`.
@Riverpod(keepAlive: true)
class SearchPageSingleProvider extends _$SearchPageSingleProvider {
  /// Set by `ref.onDispose`. This provider is autoDispose, and the filter
  /// dialog fires `createFilter` fire-and-forget on its way out — so an
  /// in-flight `_updateFilters` can land here AFTER the dialog popped. Writing
  /// `state` then throws `UnmountedRefException`, which surfaced as a failed
  /// widget test and would surface as a runtime error in the app.
  bool _disposed = false;

  @override
  SingleSearchPageState build() {
    ref.onDispose(() => _disposed = true);
    return SingleSearchPageState();
  }

  /// Starts a fresh search for [q] on this extension, resetting pagination to
  /// page 1 and locking in the current selection as the applied filter so the
  /// grid refetches immediately.
  void setQuery(String q) async {
    state = state.copyWith(
      query: q,
      page: 1,
      isLoading: true,
      appliedFilter: state.filterSelection,
    );
  }

  /// Freezes the in-progress [SingleSearchPageState.selected] into
  /// [appliedFilter]. Until this is called, edited filter controls do not yet
  /// affect the displayed results.
  void commitFilters() {
    state = state.copyWith(appliedFilter: state.filterSelection);
  }

  /// While true, filter mutations update [SingleSearchPageState.selected] only.
  ///
  /// The filter DIALOG stages its edits: a tap, a text commit or Reset writes
  /// `selected` and nothing else — no `createFilter` round trip per keystroke /
  /// per chip, and no refetch of the results grid. [applyFilters] is the single
  /// commit, fired by `Done`, by the dialog's close button and by the system back
  /// gesture (the dialog closes rather than reverts, so leaving it is a commit).
  ///
  /// The desktop overlay stages too, but with an explicit Apply: leaving it
  /// any other way discards the draft ([discardStagedFilters]).
  bool get isStagingFilters => _stagingFilters;
  bool _stagingFilters = false;

  /// [SingleSearchPageState.selected] when staging began — what
  /// [discardStagedFilters] restores.
  Map<String, List<String>> _stagingBaseline = const {};

  /// Whether a package is loaded — i.e. the filter state belongs to a real
  /// extension. Public so a disposed dialog can ask before committing.
  bool get hasLoadedPackage => state.pkg.isNotEmpty;

  void beginFilterStaging() {
    _stagingFilters = true;
    _stagingBaseline = Map.of(state.selected);
  }

  /// Leaves staging WITHOUT publishing: the draft goes back to the baseline,
  /// so a dismissed editor never leaves unapplied edits in `selected`.
  void discardStagedFilters() {
    if (!_stagingFilters) return;
    _stagingFilters = false;
    state = state.copyWith(selected: _stagingBaseline);
  }

  /// Re-derives the extension's filter catalogue for the committed selection.
  ///
  /// Public because a dialog's `dispose` cannot await: it must fire this
  /// fire-and-forget so the synchronous commit is not lost with the notifier.
  void refreshFilterCatalogue() {
    if (_stagingFilters) return;
    unawaited(_updateFilters());
  }

  /// Publishes one mutation: re-derive the catalogue, then commit it.
  ///
  /// This is the pre-staging behaviour and stays the default, so the desktop
  /// overlay's inline filters (which have no dialog around them) keep applying
  /// as the user clicks. Only the dialog sets [_stagingFilters].
  Future<void> _publishMutation() async {
    await _updateFilters();
    commitFilters();
  }

  /// Leaves staging and publishes the staged selection: one `createFilter`
  /// request and one results fetch, no matter how many controls were touched.
  Future<void> applyFilters() async {
    publishStagedFilters();
    await _updateFilters();
  }

  /// The synchronous half of [applyFilters]: clear staging and commit.
  ///
  /// Split out because a dialog's `dispose` must publish synchronously — this
  /// provider is autoDispose, so an `await` between leaving staging and
  /// committing can resume after the notifier is gone and write into a dead
  /// state object, dropping the commit with no error.
  void publishStagedFilters() {
    _stagingFilters = false;
    commitFilters();
  }

  void setPage(int p) => state = state.copyWith(page: p);

  void incPage() => state = state.copyWith(page: state.page + 1);

  void setLoading(bool l) => state = state.copyWith(isLoading: l);

  void setResult(List<ExtensionListItem> r) =>
      state = state.copyWith(result: r);

  void addResult(List<ExtensionListItem> r) =>
      state = state.copyWith(result: [...state.result, ...r]);

  void clearResult() => state = state.copyWith(result: []);

  /// Replaces the extension's filter catalogue and seeds each filter's default
  /// selection only when the row is still empty (preserves any user edits).
  void setFileNotifier(Map<String, ExtensionFilter> m) {
    final Map<String, List<String>> newSelected = Map.from(state.selected);
    for (final key in m.keys) {
      if (newSelected[key] == null || newSelected[key]!.isEmpty) {
        final def = defaultFilterSelection(m[key]!);
        newSelected[key] = def;
      }
    }
    state = state.copyWith(
      filter: Map.from(m),
      filterOrder: m.keys.toList(),
      selected: newSelected,
    );
  }

  void addFileNotifier(Map<String, ExtensionFilter> m) =>
      state = state.copyWith(filter: {...state.filter, ...m});

  void setIsUpdateFilter(bool v) => state = state.copyWith(isUpdateFilter: v);

  void setFilterValue(String key, List<String> val) async {
    final filter = state.filter[key];
    if (filter == null) return;

    final view = ExtensionFilterView.from(filter);
    final effectiveMin = view.isSingleSelect ? 1 : view.min;
    final effectiveMax = view.isSingleSelect ? 1 : view.max;

    List<String> newVal = val;
    if (newVal.length > effectiveMax) {
      if (effectiveMax == 1) {
        newVal = [newVal.last];
      } else {
        newVal = newVal.take(effectiveMax).toList();
      }
    }

    if (newVal.length < effectiveMin) {
      final current = state.selected[key] ?? [];
      if (current.length >= effectiveMin) {
        newVal = current;
      }
    }

    final newSelected = Map<String, List<String>>.from(state.selected);
    newSelected[key] = newVal;
    state = state.copyWith(selected: newSelected);
    // Staged: the dialog owns the fetch. Publishing here would re-derive the
    // filter catalogue over gRPC on every chip tap.
    if (_stagingFilters) return;
    await _publishMutation();
  }

  void setSelected(Map<String, List<String>> val) async {
    state = state.copyWith(selected: val);
    if (!_stagingFilters) await _publishMutation();
  }

  /// Sets a free-form [TextFilter] value.
  ///
  /// Separate from [setFilterValue] because a text filter's "empty" is a real
  /// state (the user cleared the box), whereas the generic path enforces
  /// `min` and would refuse to store an empty selection. An empty [value]
  /// clears the filter, exactly like the "All" chip does for a select.
  void setTextFilter(String key, String value) {
    final filter = state.filter[key];
    if (filter == null || filter.whichKind() != pb.ExtensionFilter_Kind.text) {
      return;
    }
    final trimmed = value.trim();
    final newSelected = Map<String, List<String>>.from(state.selected);
    newSelected[key] = trimmed.isEmpty ? [] : [trimmed];
    state = state.copyWith(selected: newSelected);
  }

  /// Sets a numeric [RangeFilter] value, clamping [from]/[to] to the filter's
  /// declared bounds. Range selections bypass the select/multi count limits.
  ///
  /// The wire value is `[from, to]` and no layer behind the app validates it
  /// (the Go runtime hands extensions raw strings), so an inverted range is
  /// refused here: returns false and leaves the selection unchanged.
  bool setRangeFilter(String key, int from, int to) {
    final filter = state.filter[key];
    if (filter == null || filter.whichKind() != pb.ExtensionFilter_Kind.range) {
      return false;
    }
    final r = filter.range;
    final fromClamped = from.clamp(r.min, r.max);
    final toClamped = to.clamp(r.min, r.max);
    if (fromClamped > toClamped) return false;
    final newSelected = Map<String, List<String>>.from(state.selected);
    newSelected[key] = [fromClamped.toString(), toClamped.toString()];
    state = state.copyWith(selected: newSelected);
    return true;
  }

  /// Resets a single filter key back to its extension-declared default.
  void resetFilterToDefault(String key) {
    final filter = state.filter[key];
    if (filter == null) return;
    final newSelected = Map<String, List<String>>.from(state.selected);
    newSelected[key] = defaultFilterSelection(filter);
    state = state.copyWith(selected: newSelected);
  }

  /// Clears a single filter key entirely (used for an explicit "All"/none
  /// choice on single-select filters, bypassing the min-selection limit).
  void clearFilterValue(String key) {
    final newSelected = Map<String, List<String>>.from(state.selected);
    newSelected[key] = [];
    state = state.copyWith(selected: newSelected);
  }

  Future<void> _updateFilters() async {
    // Update filters dynamically
    if (state.pkg.isNotEmpty) {
      final selectionProto = proto.FilterSelection();
      for (final key in state.filterOrder) {
        final extFilter = state.filter[key];
        if (extFilter == null) continue;
        final selectedOptionKeys = state.selected[key];
        if (selectedOptionKeys == null || selectedOptionKeys.isEmpty) {
          continue;
        }
        selectionProto.selections[key] = (proto.FilterSelectionValue()
          ..values.addAll(selectedOptionKeys));
      }

      try {
        final newFilters = await MiruCoreEndpoint.createFilter(
          state.pkg,
          filter: selectionProto,
        );

        // The dialog may have popped while this request was in flight; its
        // fire-and-forget publish is the caller that outlives the widget.
        if (_disposed) return;

        final currentKeys = state.filterOrder;
        final newKeys = newFilters.keys.toList();

        final mergedKeys = [...currentKeys];
        for (final k in newKeys) {
          if (!mergedKeys.contains(k)) {
            mergedKeys.add(k);
          }
        }
        mergedKeys.removeWhere((k) => !newKeys.contains(k));

        state = state.copyWith(filter: newFilters, filterOrder: mergedKeys);
      } catch (e) {
        logger.info(e.toString());
      }
    }
  }

  void setPkg(String pkg) {
    if (state.pkg == pkg) return;
    state = SingleSearchPageState(pkg: pkg);
  }

  Future<void> fetchInitialFilters() async {
    if (state.pkg.isEmpty) return;
    try {
      final filters = await MiruCoreEndpoint.createFilter(state.pkg);
      setFileNotifier(filters);
      commitFilters();
    } catch (e) {
      logger.info(e.toString());
    }
  }

  Future<void> clearFiltersToDefault() async {
    final Map<String, List<String>> defaultSelected = {};
    for (final key in state.filterOrder) {
      defaultSelected[key] = defaultFilterSelection(state.filter[key]!);
    }

    bool changed = false;
    for (final key in state.filterOrder) {
      final current = state.selected[key] ?? [];
      final def = defaultSelected[key] ?? [];
      if (current.length != def.length ||
          !current.every((e) => def.contains(e))) {
        changed = true;
        break;
      }
    }

    if (changed) {
      state = state.copyWith(selected: defaultSelected);
      // Staged: Reset edits the same draft as the controls; `Done` / close
      // publishes it in one go.
      if (!_stagingFilters) await _updateFilters();
    }
    if (!_stagingFilters) commitFilters();
  }
}
