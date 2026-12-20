// Chip labels of the mobile single-source filter bar.
import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart';
import 'package:miru_alpha/ui/features/search/widget/single_filter_bar.dart';

ExtensionFilter _multi() => ExtensionFilter()
  ..multiSelect = (MultiSelectFilter()
    ..title = 'Genre'
    ..min = 0
    ..max = 5
    ..options.addAll({
      'action': FilterOption()..label = 'Action',
      'drama': FilterOption()..label = 'Drama',
      'fantasy': FilterOption()..label = 'Fantasy',
    }));

ExtensionFilter _select() => ExtensionFilter()
  ..select = (SelectFilter()
    ..title = 'Status'
    ..default_2 = 'all'
    ..options.addAll({
      'all': FilterOption()..label = 'All',
      'airing': FilterOption()..label = 'Airing',
    }));

ExtensionFilter _range() => ExtensionFilter()
  ..range = (RangeFilter()
    ..title = 'Year'
    ..min = 1990
    ..max = 2025
    ..defaultMin = 2000
    ..defaultMax = 2025);

ExtensionFilter _text() =>
    ExtensionFilter()..text = (TextFilter()..title = 'Uploader');

void main() {
  test('at default the chip shows the filter title', () {
    expect(singleFilterChipLabel(_multi(), const []), 'Genre');
    expect(singleFilterChipLabel(_select(), const ['all']), 'Status');
    expect(singleFilterChipLabel(_range(), const ['2000', '2025']), 'Year');
    expect(singleFilterChipLabel(_text(), const []), 'Uploader');
  });

  test('options show the first label in option order + count', () {
    expect(
      singleFilterChipLabel(_multi(), const ['fantasy', 'action']),
      'Action +1',
    );
    expect(singleFilterChipLabel(_select(), const ['airing']), 'Airing');
  });

  test('text and range keep their title', () {
    expect(
      singleFilterChipLabel(_text(), const ['subsplease']),
      'Uploader: subsplease',
    );
    expect(
      singleFilterChipLabel(_range(), const ['2005', '2010']),
      'Year: 2005–2010',
    );
  });
}
