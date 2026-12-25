import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart';
import 'package:miru_alpha/provider/search/search_page_single_provider.dart';

/// Helper to build an ExtensionFilter (select variant) with a plain Map for options.
ExtensionFilter mkFilter(String title, String def, Map<String, String> opts) {
  final f = ExtensionFilter();
  f.select = (SelectFilter()
    ..title = title
    ..default_2 = def
    ..options.addAll(
      opts.map((k, v) => MapEntry(k, FilterOption()..label = v)),
    ));
  return f;
}

void main() {
  group('SingleSearchPageState filter selection - proto round-trip', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer();
      addTearDown(container.dispose);
    });

    test('filterSelection is empty when no filters are set', () {
      final state = container.read(searchPageSingleProviderProvider);
      expect(state.filterSelection.selections, isEmpty);
    });

    test(
      'filterSelection maps selected option keys to proto.FilterSelectionValue',
      () {
        final notifier = container.read(
          searchPageSingleProviderProvider.notifier,
        );

        notifier.setFileNotifier({
          'type': mkFilter('Type', 'all', {
            'all': 'All',
            'manga': 'Manga',
            'bangumi': 'Bangumi',
          }),
          'language': mkFilter('Language', 'en', {
            'en': 'English',
            'ja': '日本語',
          }),
        });

        notifier.setSelected({
          'type': ['manga'],
          'language': ['ja'],
        });

        final sel = notifier.state.filterSelection;
        expect(sel.selections, isNotNull);
        expect(sel.selections.containsKey('type'), isTrue);
        expect(sel.selections.containsKey('language'), isTrue);
        expect(sel.selections['type']!.values, ['manga']);
        expect(sel.selections['language']!.values, ['ja']);
      },
    );

    test('appliedFilter is copied from filterSelection on commit', () {
      final notifier = container.read(
        searchPageSingleProviderProvider.notifier,
      );

      notifier.setFileNotifier({
        'quality': mkFilter('Quality', '1080p', {
          '1080p': '1080p',
          '720p': '720p',
        }),
      });
      notifier.setSelected({
        'quality': ['720p'],
      });
      notifier.commitFilters();

      final applied = notifier.state.appliedFilter;
      expect(applied, isNotNull);
      expect(applied!.selections.length, 1);
      expect(applied.selections['quality']!.values, ['720p']);
    });

    test('filterSelection excludes empty selections', () {
      final notifier = container.read(
        searchPageSingleProviderProvider.notifier,
      );

      notifier.setFileNotifier({
        'genre': mkFilter('Genre', '', {
          'action': 'Action',
          'comedy': 'Comedy',
        }),
      });

      final sel = notifier.state.filterSelection;
      expect(sel.selections.containsKey('genre'), isFalse);
    });

    test('applied filter copyWith round-trips', () {
      final state = SingleSearchPageState();
      final sel = proto.FilterSelection();
      sel.selections['type'] = (proto.FilterSelectionValue()
        ..values.add('manga'));

      final updated = state.copyWith(page: 2, appliedFilter: sel);
      expect(updated.appliedFilter, isNotNull);
      expect(updated.appliedFilter!.selections.length, 1);
      expect(updated.appliedFilter!.selections['type']!.values, ['manga']);
      expect(updated.page, 2);
    });
  });

  group('range + default contract', () {
    late ProviderContainer container;
    late SearchPageSingleProvider notifier;

    ExtensionFilter mkRange() => ExtensionFilter()
      ..range = (RangeFilter()
        ..title = 'Year'
        ..min = 1990
        ..max = 2025
        ..defaultMin = 2000
        ..defaultMax = 2025);

    setUp(() {
      container = ProviderContainer();
      addTearDown(container.dispose);
      notifier = container.read(searchPageSingleProviderProvider.notifier);
      notifier.setFileNotifier({
        'year': mkRange(),
        'type': mkFilter('Type', 'all', {'all': 'All', 'manga': 'Manga'}),
      });
    });

    test('range starts at its declared default, wire [from, to]', () {
      expect(notifier.state.selected['year'], ['2000', '2025']);
      expect(notifier.state.isFilterAtDefault('year'), isTrue);
      expect(notifier.state.filterSelection.selections['year']!.values, [
        '2000',
        '2025',
      ]);
    });

    test('valid range is stored and moves the filter off its default', () {
      expect(notifier.setRangeFilter('year', 2005, 2010), isTrue);
      expect(notifier.state.selected['year'], ['2005', '2010']);
      expect(notifier.state.isFilterAtDefault('year'), isFalse);
    });

    test('inverted range is refused and leaves the selection as it was', () {
      notifier.setRangeFilter('year', 2005, 2010);
      expect(notifier.setRangeFilter('year', 2020, 2005), isFalse);
      expect(notifier.state.selected['year'], ['2005', '2010']);
    });

    test('out-of-bounds values clamp; a clamp that inverts is refused', () {
      expect(notifier.setRangeFilter('year', 1900, 3000), isTrue);
      expect(notifier.state.selected['year'], ['1990', '2025']);
      // both clamp to 2025 then 1990: still from > to -> refused
      expect(notifier.setRangeFilter('year', 2100, 1800), isFalse);
    });

    test('select at default vs moved; unknown key counts as default', () {
      expect(notifier.state.isFilterAtDefault('type'), isTrue);
      notifier.setSelected({
        ...notifier.state.selected,
        'type': ['manga'],
      });
      expect(notifier.state.isFilterAtDefault('type'), isFalse);
      expect(notifier.state.isFilterAtDefault('missing'), isTrue);
    });
  });
}
