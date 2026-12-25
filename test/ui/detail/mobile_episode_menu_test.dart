// Mobile episode rows: the lifted menu, what it offers per state, haptics;
// and the poster slot, which never shows the source's icon.
import 'package:flutter/services.dart';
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
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/ui/core/core/image_widget.dart';
import 'package:miru_alpha/ui/features/detail/widget/detail_cover.dart';
import 'package:miru_alpha/ui/features/detail/widget/skeleton/detail_preview.dart';
import 'package:miru_alpha/ui/features/detail/widget/skeleton/mobile_detail_skeleton.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_download_button.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/mobile_detail_silverlist.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/http/request.dart';
import 'package:miru_alpha/utils/router/router_util.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

const _url = 'detail';
final _touch = FThemeData(touch: true, colors: FColors.neutralLight);

ExtensionMeta _meta([ExtensionType type = ExtensionType.bangumi]) =>
    ExtensionMeta(
      name: 'Source',
      version: '1',
      author: '',
      license: '',
      lang: 'en',
      packageName: 'pkg',
      webSite: '',
      tags: const [],
      api: 'v2',
      type: type,
      icon: 'https://example.com/icon.png',
    );

History _row(int ep, int progress) => History(
  id: 0,
  package: 'pkg',
  url: 'ep$ep',
  detailUrl: _url,
  type: 'bangumi',
  episodeGroupId: 0,
  episodeId: ep - 1,
  title: 'Show',
  episodeTitle: 'Ep $ep',
  progress: progress,
  totalProgress: 1200,
  date: DateTime(2026),
);

/// The store without its backend.
class _Histories extends HistoryPageNotifier {
  bool fail = false;

  @override
  HistoryPageState build() =>
      HistoryPageState(history: _seed(), filteredHistory: _seed());

  @override
  Future<void> addHistory(History history) async {
    if (fail) throw StateError('offline');
    state = state.copyWith(
      history: [history, ...state.history.where((e) => e.url != history.url)],
    );
  }

  @override
  Future<void> persistMark(History row, History? next) async {
    if (fail) throw StateError('offline');
  }

  @override
  Future<void> persistRemoval(List<History> rows) async {
    if (fail) throw StateError('offline');
  }
}

/// Ep 1 finished, 2 half way.
List<History> _seed() => [_row(1, 1200), _row(2, 600)];

class _Detial extends Detial {
  @override
  DetialState build(String detailUrl, {required ExtensionMeta meta}) =>
      DetialState(
        selectedGroup: ValueNotifier(0),
        status: DetialStatus.ready,
        historyList: _seed(),
      );
}

class _Downloads extends DownloadNotifier {
  @override
  AsyncValue<DownloadState> build() => AsyncData(DownloadState());
}

void main() {
  late List<String> haptics;
  late int opened;
  late ProviderContainer container;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await I18nStatic.warmUp();
    MiruRequest.proxyBaseUrl = Uri.parse('http://127.0.0.1:1/proxy/');
  });

  Future<void> pump(
    WidgetTester tester, {
    ExtensionType type = ExtensionType.bangumi,
    int groups = 1,
    double width = 400,
    double textScale = 1,
  }) async {
    MiruSettings.seedDefaultsForTest();
    haptics = [];
    opened = 0;
    tester.view
      ..physicalSize = Size(width, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add('${call.arguments}'.split('.').last);
        }
        return null;
      },
    );
    final meta = _meta(type);
    final detailPr = detialProvider(_url, meta: meta);
    EpisodeDownload download(int ep) => switch (ep) {
      3 => EpisodeDownload(
        EpisodeDownloadPhase.downloaded,
        saved: proto.Download()..id = 1,
      ),
      _ => EpisodeDownload.none,
    };
    container = ProviderContainer(
      overrides: [
        historyPageProvider.overrideWith(_Histories.new),
        detailPr.overrideWith(_Detial.new),
        downloadProvider.overrideWith(_Downloads.new),
        detailDownloadsProvider((package: 'pkg', detailUrl: _url))
            .overrideWith((_) async => const []),
        for (var ep = 1; ep <= 3; ep++)
          episodeDownloadProvider((
            package: 'pkg',
            detailUrl: _url,
            key: episodeTaskKey('pkg', 'S1', 'Ep $ep'),
          )).overrideWithValue(download(ep)),
      ],
    );
    addTearDown(container.dispose);
    final router = GoRouter(
      navigatorKey: RouterUtil.rootNavigatorKey,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => CustomScrollView(
            slivers: [
              MobileDetailSilverlist(
                detail: Detail(
                  title: 'Show',
                  detailUrl: _url,
                  package: 'pkg',
                  episodes: [
                    for (var g = 1; g <= groups; g++)
                      ExtensionEpisodeGroup(
                        title: 'S$g',
                        urls: [
                          for (var ep = 1; ep <= 3; ep++)
                            ExtensionEpisode(name: 'Ep $ep', url: 'ep$ep'),
                        ],
                      ),
                  ],
                ),
                meta: meta,
                detailUrl: _url,
                detailPr: detailPr,
              ),
            ],
          ),
        ),
        GoRoute(
          path: '/watch',
          builder: (_, _) {
            opened++;
            return const SizedBox.shrink();
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          // Toasts need the root navigator, and that needs the delegate.
          localizationsDelegates: [
            I18nUtils.flutterI18nDelegate,
            DefaultMaterialLocalizations.delegate,
            DefaultWidgetsLocalizations.delegate,
          ],
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: FTheme(
              data: _touch,
              child: FToaster(child: child!),
            ),
          ),
        ),
      ),
    );
    // en.json is over 50 KB: decoded in an isolate, which needs real time.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
  }

  Finder row(int ep) => find.text('Ep $ep');
  Future<void> hold(WidgetTester tester, int ep) async {
    await tester.longPress(row(ep));
    await tester.pumpAndSettle();
  }

  final picker = find.byIcon(FLucideIcons.chevronsUpDown);

  History? saved(int ep) => container
      .read(historyPageProvider)
      .history
      .where((h) => h.url == 'ep$ep')
      .firstOrNull;

  testWidgets('tap opens with a tick; hold opens the menu instead', (
    tester,
  ) async {
    await pump(tester);
    await hold(tester, 2);
    expect(haptics, ['mediumImpact']);
    expect(opened, 0);
    expect(find.text('Resume'), findsOneWidget);
    expect(find.text('10m left'), findsWidgets);
    expect(find.text('Mark as watched'), findsOneWidget);
    expect(find.text('Download'), findsOneWidget);
    await tester.tapAt(const Offset(200, 880));
    await tester.pumpAndSettle();

    haptics.clear();
    await tester.tap(row(2));
    await tester.pumpAndSettle();
    expect(haptics, ['selectionClick']);
    expect(opened, greaterThan(0));
  });

  testWidgets('sliding over the menu ticks from row to row', (tester) async {
    await pump(tester);
    await hold(tester, 2);
    haptics.clear();
    final g = await tester.startGesture(tester.getCenter(find.text('Resume')));
    await tester.pump(const Duration(milliseconds: 200));
    await g.moveTo(tester.getCenter(find.text('Mark as watched')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(haptics, ['selectionClick']);
    await g.cancel();
    await tester.pumpAndSettle();
  });

  testWidgets('download glyph of a saved episode opens the same menu', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byType(EpisodeDownloadButton).last);
    await tester.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(find.text('Play'), findsOneWidget);
    expect(find.text('Show in downloads'), findsOneWidget);
    expect(find.text('Remove download'), findsOneWidget);
    expect(opened, 0);
  });

  testWidgets('mark watched: saved, shown, undo puts the position back', (
    tester,
  ) async {
    await pump(tester);
    await hold(tester, 2);
    await tester.tap(find.text('Mark as watched'));
    await tester
        .pumpAndSettle(
          const Duration(milliseconds: 50),
          EnginePhase.sendSemanticsUpdate,
          const Duration(seconds: 2),
        )
        .catchError((_) => 0);
    expect(saved(2)!.progress, 1200);
    expect(find.text('Watched'), findsNWidgets(2));
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(saved(2)!.progress, 600);
    expect(find.text('Watched'), findsOneWidget);
  });

  testWidgets('mark unwatched drops only that row', (tester) async {
    await pump(tester);
    await hold(tester, 1);
    await tester.tap(find.text('Mark as unwatched'));
    await tester.pumpAndSettle();
    expect(saved(1), isNull);
    expect(saved(2), isNotNull, reason: 'both have id 0');
    expect(find.text('Watched'), findsNothing);
  });

  testWidgets('undo still works once the page is gone', (tester) async {
    await pump(tester);
    await hold(tester, 2);
    await tester.tap(find.text('Mark as watched'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(saved(2)!.progress, 1200);
    RouterUtil.rootNavigatorKey.currentContext!.go('/watch');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(MobileDetailSilverlist), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 6));
    expect(saved(2)!.progress, 600);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a failed save changes nothing', (tester) async {
    await pump(tester);
    (container.read(historyPageProvider.notifier) as _Histories).fail = true;
    await hold(tester, 1);
    await tester.tap(find.text('Mark as unwatched'));
    await tester.pumpAndSettle();
    // written once the undo is over
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(saved(1), isNotNull);
    expect(find.text('Watched'), findsOneWidget);
    expect(find.text('Undo'), findsNothing);
  });

  testWidgets('chapters are read; one group has no picker', (tester) async {
    await pump(tester, type: ExtensionType.manga);
    expect(picker, findsNothing);
    await hold(tester, 3);
    expect(find.text('Mark as read'), findsOneWidget);
  });

  testWidgets('two groups, 320 wide, 2× text: picker, no overflow', (
    tester,
  ) async {
    await pump(tester, groups: 2, width: 320, textScale: 2);
    expect(picker, findsOneWidget);
    expect(tester.takeException(), isNull);
    await hold(tester, 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('poster slot: the cover or a placeholder, never the icon', (
    tester,
  ) async {
    Future<ImageWidget> cover(DetailPreview preview, [Object? error]) async {
      await tester.pumpWidget(
        MaterialApp(
          home: FTheme(
            data: _touch,
            child: MobileDetailSkeletonPage(
              key: UniqueKey(),
              meta: _meta(),
              preview: preview,
              fetchError: error,
            ),
          ),
        ),
      );
      await tester.pump();
      return tester.widget(
        find.descendant(
          of: find.byType(DetailCover),
          matching: find.byType(ImageWidget),
        ),
      );
    }

    final placeholder = find.byIcon(FLucideIcons.image);
    expect((await cover(const DetailPreview())).imageUrl, isEmpty);
    expect(placeholder, findsNothing, reason: 'still loading');
    expect((await cover(const DetailPreview(), 'x')).imageUrl, isEmpty);
    expect(placeholder, findsOneWidget);
    final known = DetailPreview.of([
      (title: '', cover: null),
      (title: 'Show', cover: 'https://example.com/c.jpg'),
    ]);
    expect(known.title, 'Show');
    expect((await cover(known)).imageUrl, 'https://example.com/c.jpg');
    await tester.pumpWidget(const SizedBox());
  });
}
