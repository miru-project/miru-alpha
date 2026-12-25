// Long episode lists: opens where the reader is, ranges, filters, jump, and
// an order that is remembered. Only what is on screen is built.
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/provider/download/episode_download_provider.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/mobile_detail_silverlist.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/mobile_detail_tile.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_filter_pill.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

final _meta = ExtensionMeta(
  name: 'Source',
  version: '1',
  author: '',
  license: '',
  lang: 'en',
  packageName: 'pkg',
  webSite: '',
  tags: const [],
  api: 'v2',
  type: ExtensionType.manga,
);

class _Detial extends Detial {
  _Detial(this.read);

  /// Chapter → percent, opened in this order.
  final Map<int, int> read;

  @override
  DetialState build(String detailUrl, {required ExtensionMeta meta}) =>
      DetialState(
        selectedGroup: ValueNotifier(0),
        status: DetialStatus.ready,
        historyList: [
          for (final (at, e) in read.entries.indexed)
            History(
              package: 'pkg',
              url: '${e.key}',
              detailUrl: 'd',
              type: 'manga',
              episodeGroupId: 0,
              episodeId: e.key,
              title: '',
              episodeTitle: '',
              progress: e.value,
              totalProgress: 100,
              date: DateTime(2026).add(Duration(minutes: at)),
            ),
        ],
      );
}

class _Downloads extends DownloadNotifier {
  @override
  AsyncValue<DownloadState> build() => AsyncData(DownloadState());
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await I18nStatic.warmUp();
  });
  setUp(MiruSettings.seedDefaultsForTest);

  Future<void> pump(
    WidgetTester tester, {
    int count = 288,
    bool newestFirst = false,
    Map<int, int> read = const {},
    bool emptyFirst = false,
  }) async {
    tester.view
      ..physicalSize = const Size(400, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final all = [
      for (var i = 1; i <= count; i++)
        ExtensionEpisode(name: 'Chapter $i', url: '$i'),
    ];
    final detailPr = detialProvider('d', meta: _meta);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => CustomScrollView(
            slivers: [
              const SliverToBoxAdapter(child: SizedBox(height: 300)),
              MobileDetailSilverlist(
                key: UniqueKey(),
                detail: Detail(
                  title: 'T',
                  detailUrl: 'd',
                  package: 'pkg',
                  episodes: [
                    if (emptyFirst)
                      ExtensionEpisodeGroup(title: 'Sub', urls: const []),
                    if (count > 0)
                      ExtensionEpisodeGroup(
                        title: 'S',
                        urls: newestFirst ? all.reversed.toList() : all,
                      ),
                  ],
                ),
                meta: _meta,
                detailUrl: 'd',
                detailPr: detailPr,
              ),
            ],
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          detailPr.overrideWith(() => _Detial(read)),
          downloadProvider.overrideWith(_Downloads.new),
          detailDownloadsProvider((package: 'pkg', detailUrl: 'd'))
              .overrideWith(
                (_) async => [
                  proto.Download(
                    id: 1,
                    key: episodeTaskKey('pkg', 'S', 'Chapter 250'),
                  ),
                ],
              ),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          builder: (_, child) => FTheme(
            data: FThemeData(touch: true, colors: FColors.neutralLight),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder pill(String t) => find.widgetWithText(EpisodeFilterPill, t);
  Finder row(int i) => find.text('Chapter $i');
  String first(WidgetTester tester) => tester
      .widgetList<MobileDetailTile>(find.byType(MobileDetailTile))
      .first
      .item
      .name;
  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  for (final newestFirst in [false, true]) {
    testWidgets('opens on the range the reader is in; jump finds the row '
        '(source newest first: $newestFirst)', (tester) async {
      await pump(tester, newestFirst: newestFirst, read: {2: 9, 143: 24});
      expect(first(tester), 'Chapter 101');
      expect(
        tester.widgetList(find.byType(MobileDetailTile)).length,
        lessThan(40),
        reason: 'built as they scroll in',
      );
      expect(row(143), findsNothing);
      expect(find.text('Ch 143'), findsNothing, reason: 'Play is in sight');
      await tap(tester, find.byIcon(FLucideIcons.locateFixed));
      expect(row(143).hitTestable(), findsOneWidget);
      final tile = tester.widget<MobileDetailTile>(
        find.ancestor(of: row(143), matching: find.byType(MobileDetailTile)),
      );
      expect(tile.current, isTrue);
      // Play has scrolled away: it joins the pinned bar.
      expect(find.text('Ch 143').hitTestable(), findsOneWidget);
      expect(pill('Unread').hitTestable(), findsOneWidget);
      final top = tester.getRect(find.byType(MobileDetailTile).first).top;
      expect(top, lessThan(900));
      expect(tile.idx, newestFirst ? 145 : 142, reason: 'source index');
    });
  }

  testWidgets('ranges and filters', (tester) async {
    await pump(tester, read: {1: 100, 2: 100, 3: 50});
    expect(first(tester), 'Chapter 1');
    await tap(tester, pill('Unread'));
    expect(first(tester), 'Chapter 3');
    await tap(tester, pill('Downloaded'));
    expect(find.byType(MobileDetailTile), findsOneWidget);
    expect(row(250), findsOneWidget);
    await tap(tester, pill('201–288'));
    expect(first(tester), 'Chapter 201');
    // From deep in the list, a new range starts at its first row.
    await tester.drag(row(203), const Offset(0, -700));
    await tester.pumpAndSettle();
    expect(row(201), findsNothing);
    await tap(tester, pill('1–100'));
    expect(row(1).hitTestable(), findsOneWidget);
  });

  testWidgets('order is remembered', (tester) async {
    await pump(tester, count: 20);
    await tester.tap(find.byIcon(FLucideIcons.arrowDown01));
    await tester.pumpAndSettle();
    expect(first(tester), 'Chapter 20');
    await pump(tester, count: 20);
    expect(first(tester), 'Chapter 20');
  });

  testWidgets('nothing listed: says so, with a way out', (tester) async {
    await pump(tester, count: 0);
    expect(find.text('No chapters'), findsOneWidget);
    expect(find.text('Open website'), findsOneWidget);
  });

  testWidgets('an empty group leaves the way to the others', (tester) async {
    await pump(tester, count: 3, emptyFirst: true);
    expect(find.text('Chapter 1'), findsNothing);
    await tap(tester, find.text('Sub'));
    await tester.tap(find.text('S').last);
    await tester.pumpAndSettle();
    expect(find.text('Chapter 1'), findsOneWidget);
  });
}
