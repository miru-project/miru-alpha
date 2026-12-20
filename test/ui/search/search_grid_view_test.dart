import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/provider/search/search_page_single_provider.dart';
import 'package:miru_alpha/ui/core/grid_view/index.dart';
import 'package:miru_alpha/ui/features/search/widget/search_grid_view.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

class _FakeSingle extends SearchPageSingleProvider {
  @override
  SingleSearchPageState build() => SingleSearchPageState();
}

final _meta = ExtensionMeta(
  name: 'Src',
  version: '1',
  author: '',
  license: '',
  lang: 'en',
  packageName: 'pkg',
  webSite: '',
  tags: const [],
  api: '1',
  type: ExtensionType.manga,
);

List<ExtensionListItem> _items(int from, int n) => [
  for (var i = from; i < from + n; i++)
    ExtensionListItem(title: 'T$i', url: 'u$i', cover: ''),
];

/// Pumps the mobile grid with page 1 = [first]; page N answers from [pages]
/// (a Completer lets a test hold a page in flight).
late ProviderContainer _container;

Future<ScrollController> _pump(
  WidgetTester tester,
  List<ExtensionListItem> first,
  Map<int, FutureOr<List<ExtensionListItem>> Function()> pages,
) async {
  tester.view.physicalSize = const Size(412 * 3, 900 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    // no Riverpod auto-retry: a failed page must surface as the footer
    retry: (_, _) => null,
    overrides: [
      searchPageSingleProviderProvider.overrideWith(_FakeSingle.new),
      for (final e in pages.entries)
        fetchExtensionSearchLatestProvider(
          'pkg',
          e.key,
          query: '',
        ).overrideWith((ref) async => e.value()),
    ],
  );
  addTearDown(container.dispose);
  _container = container;
  final controller = ScrollController();
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: FTheme(
          data: FThemeData(touch: true, colors: FColors.neutralLight),
          child: Scaffold(
            body: LayoutBuilder(
              builder: (context, cons) => SearchGridView(
                scrollController: controller,
                cons: cons,
                meta: _meta,
                res: first,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return controller;
}

Future<void> _toBottom(WidgetTester tester, ScrollController c) async {
  c.jumpTo(c.position.maxScrollExtent);
  await tester.pump();
}

void main() {
  setUp(MiruSettings.seedDefaultsForTest);

  testWidgets('bottom: skeleton row while the next page loads, then it lands', (
    tester,
  ) async {
    final gate = Completer<List<ExtensionListItem>>();
    final c = await _pump(tester, _items(0, 20), {2: () => gate.future});
    await _toBottom(tester, c);
    // 20 is a full row: one more row (2) of skeleton tiles
    expect(find.byType(MobileTileLoadingBox), findsNWidgets(2));

    gate.complete(_items(20, 20));
    await tester.pump();
    await tester.pump();
    expect(find.byType(MobileTileLoadingBox), findsNothing);
    await _toBottom(tester, c);
    expect(find.text('T39'), findsWidgets);
  });

  testWidgets('odd count: skeletons finish the row, then one more row', (
    tester,
  ) async {
    final gate = Completer<List<ExtensionListItem>>();
    final c = await _pump(tester, _items(0, 19), {2: () => gate.future});
    await _toBottom(tester, c);
    expect(find.byType(MobileTileLoadingBox), findsNWidgets(3));
    gate.complete(const []);
    await tester.pump();
  });

  testWidgets('page info under the grid, then End of results', (tester) async {
    final c = await _pump(tester, _items(0, 20), {
      2: () => _items(20, 20),
      3: () => const [],
    });
    await _toBottom(tester, c);
    await tester.pump();
    await tester.pump();
    // page 2 landed; page 3 is prefetched (empty) -> end
    await _toBottom(tester, c);
    await tester.pump();
    await tester.pump();
    await _toBottom(tester, c);
    expect(find.text('search.end_of_results'.i18n), findsOneWidget);
    expect(find.byType(MobileTileLoadingBox), findsNothing);
  });

  testWidgets('a failed page shows Retry; Retry loads it', (tester) async {
    var calls = 0;
    final c = await _pump(tester, _items(0, 20), {
      2: () {
        calls++;
        if (calls == 1) throw StateError('offline');
        return _items(20, 4);
      },
    });
    await _toBottom(tester, c);
    await tester.pump();
    await tester.pump();
    await _toBottom(tester, c);
    expect(find.text('search.page_failed'.i18n), findsOneWidget);

    await tester.tap(find.text('search.retry'.i18n));
    await tester.pump();
    await tester.pump();
    await _toBottom(tester, c);
    expect(find.text('search.page_failed'.i18n), findsNothing);
    expect(find.text('T23'), findsWidgets);
    // forui press-feedback timer from the Retry tap (shimmer never settles)
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('a repeated page tail is skipped; all-repeat page = end', (
    tester,
  ) async {
    final c = await _pump(tester, _items(0, 20), {
      // overlaps page 1 by 2, then 2 new
      2: () => [..._items(18, 2), ..._items(20, 2)],
      3: () => _items(0, 4),
    });
    await _toBottom(tester, c);
    await tester.pump();
    await tester.pump();
    await _toBottom(tester, c);
    await tester.pump();
    await tester.pump();
    await _toBottom(tester, c);
    // 20 + 2 new; the 2 repeats and the all-repeat page 3 are dropped
    expect(
      _container.read(searchPageSingleProviderProvider).result,
      hasLength(22),
    );
    expect(find.text('T21'), findsWidgets);
    expect(find.text('search.end_of_results'.i18n), findsOneWidget);
  });

  testWidgets('empty first page: empty state, no grid', (tester) async {
    await _pump(tester, const [], const {});
    expect(find.text('search.no_titles'.i18n), findsOneWidget);
    expect(find.byType(MobileTileLoadingBox), findsNothing);
  });
}
