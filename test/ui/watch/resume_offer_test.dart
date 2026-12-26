import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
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
  setUpAll(() async {
    await I18nStatic.warmUp();
    // real widths: the test font is far wider
    final fonts = await rootBundle.loadString('FontManifest.json');
    for (final font in jsonDecode(fonts) as List) {
      final loader = FontLoader(font['family'] as String);
      for (final file in font['fonts'] as List) {
        loader.addFont(rootBundle.load(file['asset'] as String));
      }
      await loader.load();
    }
  });
  setUp(() {
    MiruSettings.seedDefaultsForTest();
    _History.saved.clear();
  });

  final vid = videoPlayerProvider(null);
  final ep = episodeProvider(_param);

  Future<ProviderContainer> open(WidgetTester tester, Size size) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    final c = ProviderContainer(
      overrides: [
        videoPlayerProvider.overrideWith2((_) => _Player()),
        downloadProvider.overrideWith(_Downloads.new),
        historyPageProvider.overrideWith(_History.new),
        favoritePageProvider.overrideWith(_Favorites.new),
      ],
    );
    addTearDown(c.dispose);
    final full = size.width > size.height;
    final view = WatchVideoViewport(
      vidPr: vid,
      epProvider: ep,
      meta: _param.meta,
      title: 'Show',
      episodeName: 'Episode 1',
      videoType: '',
      fullscreen: full,
      onToggleFullscreen: () {},
      onClose: () {},
      surface: const ColoredBox(color: Colors.teal),
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          home: FTheme(
            data: ThemeUtils.resolveDarkTheme('zinc', 'none').touch,
            child: full
                ? view
                : Align(
                    alignment: Alignment.topCenter,
                    child: AspectRatio(aspectRatio: 16 / 9, child: view),
                  ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    return c;
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 12));
  }

  final offer = find.text('Resume 08:32');

  for (final size in const [Size(390, 844), Size(915, 412)]) {
    testWidgets('starts at the beginning, resumes on tap ($size)', (
      tester,
    ) async {
      final c = await open(tester, size);
      expect(c.read(vid).position, Duration.zero);
      expect(offer, findsOneWidget);
      await tester.tap(offer);
      await tester.pump();
      expect(c.read(vid).position, const Duration(seconds: 512));
      await tester.pump(const Duration(milliseconds: 300));
      expect(offer, findsNothing);
      await close(tester);
    });
  }

  testWidgets('clear of the play disc, an hour in, on a small phone', (
    tester,
  ) async {
    _row
      ..progress = 4112
      ..totalProgress = 7200;
    addTearDown(
      () => _row
        ..progress = 512
        ..totalProgress = 1200,
    );
    final c = await open(tester, const Size(360, 780));
    (c.read(vid.notifier) as _Player).lasts(const Duration(hours: 2));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Resume 1:08:32'), findsOneWidget);
    expect(
      tester.getRect(find.widgetWithText(FButton, 'Resume 1:08:32')).right,
      lessThan(360 / 2 - 28),
    );
    await close(tester);
  });

  testWidgets('offered past the place too, until taken', (tester) async {
    final c = await open(tester, const Size(390, 844));
    final player = c.read(vid.notifier) as _Player;
    Future<void> at(Duration position) async {
      player.at(position);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    await at(const Duration(seconds: 61));
    expect(offer, findsOneWidget);
    await at(const Duration(seconds: 700));
    // watching on saves a new place, the offer keeps the old one
    c
        .read(ep.notifier)
        .saveWatched(const Duration(seconds: 700), const Duration(minutes: 20));
    await tester.pump();
    await tester.tap(offer);
    expect(c.read(vid).position, const Duration(seconds: 512));
    await at(const Duration(seconds: 700));
    expect(offer, findsNothing);
    await at(Duration.zero);
    expect(offer, findsOneWidget);
    c.read(ep.notifier).selectEpisode(0, 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(offer, findsNothing);
    await close(tester);
  });

  testWidgets('comes and goes with the controls', (tester) async {
    final c = await open(tester, const Size(390, 844));
    expect(offer, findsOneWidget);
    c.read(vid.notifier).setShowControls(false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(offer, findsNothing);
    c.read(vid.notifier).setShowControls(true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(offer, findsOneWidget);
    await close(tester);
  });

  testWidgets('a short look keeps the saved place', (tester) async {
    final c = await open(tester, const Size(390, 844));
    const total = Duration(minutes: 20);
    final episode = c.read(ep.notifier);
    episode.saveWatched(const Duration(seconds: 8), total);
    await tester.pump();
    expect(_History.saved, isEmpty);
    episode.saveWatched(const Duration(seconds: 90), total);
    await tester.pump();
    expect(_History.saved.single.progress, 90);
    await close(tester);
  });
}
