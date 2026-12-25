import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/model/watch_result.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/provider/watch/epidsode_provider.dart';
import 'package:miru_alpha/provider/watch/video_player_provider.dart';
import 'package:miru_alpha/provider/watch/watch_pip_provider.dart';
import 'package:miru_alpha/ui/features/watch/mobile_watch_page.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_hud.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_overlay_atoms.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_loading_viewport.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_video_viewport.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/theme.dart';
import 'package:video_player/video_player.dart';

class _Player extends VideoPlayerNotifier {
  void breaks() => state = state.copyWith(playerError: '403');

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
      position: const Duration(minutes: 5),
      duration: const Duration(minutes: 20),
    );
  }
}

/// Loads when told to.
class _Session extends WatchSession {
  @override
  Future<void> load({
    required String watchUrl,
    required String detailUrl,
    required ExtensionMeta meta,
    String? mirrorUrl,
  }) async => state = const AsyncLoading();

  void arrive() => state = AsyncData(
    WatchResult(data: proto.Download()..savePath = '/tmp/v.mp4'),
  );
}

class _Downloads extends DownloadNotifier {
  @override
  AsyncValue<DownloadState> build() =>
      AsyncData(DownloadState(history: const [], active: const []));
}

class _History extends HistoryPageNotifier {
  @override
  HistoryPageState build() =>
      HistoryPageState(history: const [], filteredHistory: const []);

  static final saved = <History>[];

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

  testWidgets('the next episode loads in landscape, auto rotation stays on', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(915, 412);
    addTearDown(tester.view.reset);
    final turns = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemChrome.setPreferredOrientations') {
          turns.add('${(call.arguments as List).first}');
        }
        return null;
      },
    );
    final c = ProviderContainer(
      overrides: [
        videoPlayerProvider.overrideWith2((_) => _Player()),
        watchSessionProvider.overrideWith(_Session.new),
        downloadProvider.overrideWith(_Downloads.new),
        historyPageProvider.overrideWith(_History.new),
        favoritePageProvider.overrideWith(_Favorites.new),
      ],
    );
    addTearDown(c.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          home: FTheme(
            data: ThemeUtils.resolveDarkTheme('zinc', 'none').touch,
            child: MobileWatchPage(param: _param),
          ),
        ),
      ),
    );
    Future<void> arrive() async {
      await tester.pump();
      (c.read(watchSessionProvider.notifier) as _Session).arrive();
      await tester.pump();
      await tester.pump();
    }

    bool rotates() => tester
        .widget<PlayerAutoRotateButton>(find.byType(PlayerAutoRotateButton))
        .enabled;

    await arrive();
    expect(turns.last, contains('landscape'));

    // switching it on says so, for a moment
    tester
        .widget<PlayerAutoRotateButton>(find.byType(PlayerAutoRotateButton))
        .onPress();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(rotates(), isTrue);
    expect(find.byType(PlayerHud), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump();
    expect(find.byType(PlayerHud), findsNothing);

    turns.clear();
    final episodes = c.read(episodeProvider(_param).notifier);
    // the one playing: nothing to leave
    episodes.selectEpisode(0, 0);
    await tester.pump();
    expect(_History.saved, isEmpty);
    episodes.selectEpisode(0, 1);
    await tester.pump();
    // the place in the episode left, not in the one picked
    expect(_History.saved.single.url, 'https://x/1');
    expect(_History.saved.single.progress, 300);
    await tester.pump();
    expect(find.byType(WatchLoadingViewport), findsOneWidget);
    expect(find.text('Episode 2'), findsWidgets);
    await arrive();
    expect(find.byType(WatchVideoViewport), findsOneWidget);
    expect(turns.where((t) => t.contains('portrait')), isEmpty);
    expect(
      tester.widget<WatchVideoViewport>(find.byType(WatchVideoViewport)),
      isA<WatchVideoViewport>().having((v) => v.fullscreen, 'full', isTrue),
    );
    expect(rotates(), isTrue);

    // two quick picks save the one that played, once
    episodes.selectEpisode(0, 2);
    episodes.selectEpisode(0, 0);
    await tester.pump();
    expect(_History.saved.map((h) => h.url), ['https://x/1', 'https://x/2']);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('a player error mid-pull puts the picture back', (tester) async {
    MiruSettings.setSettingSync(SettingKey.playerPip, 'true');
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 800);
    addTearDown(tester.view.reset);
    final c = ProviderContainer(
      overrides: [
        videoPlayerProvider.overrideWith2((_) => _Player()),
        watchSessionProvider.overrideWith(_Session.new),
        downloadProvider.overrideWith(_Downloads.new),
        historyPageProvider.overrideWith(_History.new),
        favoritePageProvider.overrideWith(_Favorites.new),
      ],
    );
    addTearDown(c.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          home: FTheme(
            data: ThemeUtils.resolveDarkTheme('zinc', 'none').touch,
            child: MobileWatchPage(param: _param),
          ),
        ),
      ),
    );
    await tester.pump();
    (c.read(watchSessionProvider.notifier) as _Session).arrive();
    await tester.pump();
    await tester.pump();
    final finger = await tester.startGesture(const Offset(200, 60));
    for (var i = 0; i < 5; i++) {
      await finger.moveBy(const Offset(0, 25));
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(c.read(watchPipProvider)?.phase, WatchPipPhase.pulled);
    (c.read(c.read(watchPipProvider)!.vidPr.notifier) as _Player).breaks();
    await tester.pump();
    await tester.pump();
    expect(c.read(watchPipProvider)?.phase, WatchPipPhase.returning);
    await finger.up();
    await tester.pump();
    expect(c.read(watchPipProvider)?.phase, WatchPipPhase.returning);
    c.read(watchPipProvider.notifier).finish();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  });
}
