// A page of the tab shell opened from the video, which lies over the shell.
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/provider/watch/epidsode_provider.dart';
import 'package:miru_alpha/provider/watch/video_player_provider.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_video_viewport.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/router/push_tab.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/theme.dart';
import 'package:video_player/video_player.dart';

class _Player extends VideoPlayerNotifier {
  @override
  void seek(Duration position) => at(position);

  void lasts(Duration duration) => state = state.copyWith(duration: duration);

  void at(Duration position) => state = state.copyWith(position: position);

  @override
  VideoPlayerTickState build(
    String? mediaUrl, {
    Map<String, String>? headers,
    Size? initialRatio,
    ExtensionBangumiWatchTorrent? torrent,
    String? localPath,
    Map<String, String> qualityMap = const {},
  }) {
    vidController = VideoPlayerController.networkUrl(Uri.parse('https://x/v'));
    return VideoPlayerTickState(
      showControls: true,
      duration: const Duration(minutes: 20),
    );
  }
}

class _Downloads extends DownloadNotifier {
  @override
  AsyncValue<DownloadState> build() =>
      AsyncData(DownloadState(history: const [], active: const []));
}

final _row = History(
  package: 'test.pkg',
  url: 'https://x/1',
  detailUrl: 'https://x',
  type: 'bangumi',
  episodeGroupId: 0,
  episodeId: 0,
  title: 'Show',
  episodeTitle: 'Episode 1',
  progress: 512,
  totalProgress: 1200,
  date: DateTime(2026),
);

class _History extends HistoryPageNotifier {
  static final saved = <History>[];

  @override
  HistoryPageState build() =>
      HistoryPageState(history: [_row], filteredHistory: const []);

  @override
  Future<void> addHistory(History history) async => saved.add(history);
}

class _Favorites extends FavoritePageNotifier {
  @override
  FavoritePageState build() => FavoritePageState(
    favorites: const [],
    favoriteGroups: const [],
    filteredFavorites: const [],
    selectedFavoriteGroups: const [],
  );
}

final _param = WatchParams(
  meta: ExtensionMeta(
    name: 'ExampleA',
    version: '1',
    author: 't',
    license: 'MIT',
    lang: 'en',
    packageName: 'test.pkg',
    webSite: 'https://example.com',
    description: '',
    tags: const [],
    api: 'v2',
    type: ExtensionType.bangumi,
  ),
  type: ExtensionType.bangumi,
  url: 'https://x/1',
  selectedGroupIndex: 0,
  selectedEpisodeIndex: 0,
  name: 'Show',
  detailImageUrl: '',
  detailUrl: 'https://x',
  savePath: null,
  epGroup: [
    ExtensionEpisodeGroup(
      title: 'S1',
      urls: [
        for (var i = 1; i <= 3; i++)
          ExtensionEpisode(name: 'Episode $i', url: 'https://x/$i'),
      ],
    ),
  ],
);

void main() {
  setUpAll(I18nStatic.warmUp);
  setUp(MiruSettings.seedDefaultsForTest);

  Future<(GoRouter, List<String>)> open(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final popped = <String>[];
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/watch',
          builder: (_, _) => PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) => popped.add('$didPop'),
            child: WatchVideoViewport(
              vidPr: videoPlayerProvider(null),
              epProvider: episodeProvider(_param),
              meta: _param.meta,
              title: 'Show',
              episodeName: 'Episode 1',
              videoType: '',
              fullscreen: false,
              onToggleFullscreen: () {},
              onClose: () {},
              surface: const ColoredBox(color: Colors.teal),
            ),
          ),
        ),
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => shell,
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/home',
                  builder: (_, _) => const Text('home'),
                  routes: [
                    GoRoute(
                      path: 'queue',
                      builder: (_, state) =>
                          Text('queue ${state.uri.queryParameters['tab']}'),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          videoPlayerProvider.overrideWith2((_) => _Player()),
          downloadProvider.overrideWith(_Downloads.new),
          historyPageProvider.overrideWith(_History.new),
          favoritePageProvider.overrideWith(_Favorites.new),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          builder: (_, child) => FTheme(
            data: ThemeUtils.resolveDarkTheme('zinc', 'none').touch,
            child: child!,
          ),
        ),
      ),
    );
    router.push('/watch');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(WatchVideoViewport), findsOneWidget);
    return (router, popped);
  }

  testWidgets('leaves the video first, back leads home', (tester) async {
    final (router, popped) = await open(tester);
    pushTab(
      tester.element(find.byType(WatchVideoViewport)),
      '/home/queue?tab=x',
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
    expect(find.text('queue x'), findsOneWidget);
    expect(find.byType(WatchVideoViewport), findsNothing);
    expect(popped, ['true'], reason: 'the page saves its place on that');
    router.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('home'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 12));
  });

  testWidgets('title detail: pushed once, returned to when it lies under', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/search',
      routes: [
        GoRoute(path: '/watch', builder: (_, _) => const Text('reader')),
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => shell,
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/search',
                  builder: (_, _) => const Text('history'),
                  routes: [
                    GoRoute(
                      path: 'single/detail',
                      builder: (_, state) =>
                          Text('detail ${(state.extra! as DetailParam).url}'),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    Future<void> readThenDetail(String url) async {
      router.push('/watch');
      await tester.pumpAndSettle();
      openTitleDetail(
        tester.element(find.text('reader')),
        meta: _param.meta,
        url: url,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('reader'), findsNothing);
      expect(find.text('detail $url'), findsOneWidget);
    }

    // from history
    await readThenDetail('a');
    // from the detail page: back to it, one pop from history
    await readThenDetail('a');
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('history'), findsOneWidget);
    // from another title's detail
    await readThenDetail('a');
    await readThenDetail('b');
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('detail a'), findsOneWidget);
  });
}
