import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart'
    as pb;
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/provider/watch/epidsode_provider.dart';
import 'package:miru_alpha/provider/watch/video_player_provider.dart';
import 'package:miru_alpha/ui/core/widget/eq_bars.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/mobile_gesture.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/mobile_landscape_controls.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_hud.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_overlay_atoms.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_seek_burst.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_theme.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/side_settings_menu.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_content_body.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_header_section.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_stage.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_stage_canvas.dart';
import 'package:miru_alpha/utils/watch/watch_failure.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_video_viewport.dart';
import 'package:miru_alpha/utils/core/episode_label.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/primary_ink.dart';
import 'package:miru_alpha/utils/theme/theme.dart';
import 'package:video_player/video_player.dart';

/// No engine, no channels.
class _Player extends VideoPlayerNotifier {
  @override
  VideoPlayerTickState build(
    String? mediaUrl, {
    List<pb.ExtensionBangumiWatchSubtitle>? subtitlesRaw,
    Map<String, String>? headers,
    Size? initialRatio,
    ExtensionBangumiWatchTorrent? torrent,
    String? localPath,
    pb.ExtensionWatch? v2watch,
    Map<String, String> qualityMap = const {},
  }) {
    vidController = VideoPlayerController.networkUrl(Uri.parse('https://x/v'));
    return VideoPlayerTickState(isPlaying: false, speed: 1.5);
  }

  @override
  void seek(Duration position) => state = state.copyWith(position: position);

  @override
  void setSpeed(double speed) => state = state.copyWith(speed: speed);

  @override
  void playOrPause() => state = state.copyWith(isPlaying: !state.isPlaying);

  void fail(String error) => state = state.copyWith(playerError: error);
}

/// Plays a download that is not there.
class _GonePlayer extends _Player {
  @override
  VideoPlayerTickState build(
    String? mediaUrl, {
    List<pb.ExtensionBangumiWatchSubtitle>? subtitlesRaw,
    Map<String, String>? headers,
    Size? initialRatio,
    ExtensionBangumiWatchTorrent? torrent,
    String? localPath,
    pb.ExtensionWatch? v2watch,
    Map<String, String> qualityMap = const {},
  }) {
    final state = super.build(mediaUrl);
    vidController = VideoPlayerController.file(File('/nowhere/e1.mp4'));
    return state;
  }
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

final _vid = videoPlayerProvider(null);

final _meta = ExtensionMeta(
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
);

final _ep = episodeProvider(_params());

WatchParams _params({int selected = 0, int count = 3}) => WatchParams(
  meta: _meta,
  type: ExtensionType.bangumi,
  url: 'https://x/1',
  selectedGroupIndex: 0,
  selectedEpisodeIndex: selected,
  name: 'Show',
  detailImageUrl: '',
  detailUrl: 'https://x',
  savePath: null,
  epGroup: [
    ExtensionEpisodeGroup(
      title: 'S1',
      urls: [
        for (var i = 1; i <= count; i++)
          ExtensionEpisode(name: 'Episode $i', url: 'https://x/$i'),
      ],
    ),
  ],
);

final _light = ThemeUtils.resolveTheme('zinc', 'none').touch;

Future<ProviderContainer> _pump(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(915, 412),
  EdgeInsets padding = EdgeInsets.zero,
  _Player Function() player = _Player.new,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [
      _vid.overrideWith(player),
      downloadProvider.overrideWith(_Downloads.new),
      historyPageProvider.overrideWith(_History.new),
      favoritePageProvider.overrideWith(_Favorites.new),
    ],
  );
  addTearDown(container.dispose);
  container.listen(_vid, (_, _) {});
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: FTheme(
          data: _light,
          child: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(padding: padding),
              child: Material(child: child),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return container;
}

Widget _landscape() => PlayerTheme(
  child: MobileLandscapeControls(
    vidPr: _vid,
    epProvider: _ep,
    title: 'Show',
    episodeName: 'Episode 1',
    videoType: '',
    onToggleFullscreen: () {},
    onClose: () {},
    autoRotate: false,
    onToggleAutoRotate: () {},
  ),
);

Widget _portrait() => WatchVideoViewport(
  vidPr: _vid,
  epProvider: _ep,
  meta: _meta,
  title: 'Show',
  episodeName: 'Episode 1',
  videoType: '',
  fullscreen: false,
  onToggleFullscreen: () {},
  onClose: () {},
  autoRotate: false,
  onToggleAutoRotate: () {},
  surface: const SizedBox.expand(),
);

/// Records the height of every bar drawn.
class _Bars extends Fake implements Canvas {
  final heights = <double>[];
  @override
  void drawRRect(RRect rrect, Paint paint) =>
      heights.add(double.parse(rrect.height.toStringAsFixed(3)));
}

void main() {
  setUpAll(() {
    MiruSettings.seedDefaultsForTest();
    TestWidgetsFlutterBinding.ensureInitialized();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final name in const [
      'com.kurenai7968.volume_controller.method',
      'com.kurenai7968.volume_controller.',
    ]) {
      messenger.setMockMethodCallHandler(MethodChannel(name), (_) async => 0.5);
    }
  });

  test('episodeLine says the number once', () {
    String rest(String name) =>
        episodeLine(name, '2').split(' · ').skip(1).join();
    expect(rest('Ep 2: Mimi the Girl'), 'Mimi the Girl');
    expect(rest('Mimi the Girl'), 'Mimi the Girl');
    for (final bare in ['Episode 2', 'Ep 2', '2', '']) {
      expect(rest(bare), '', reason: bare);
    }
  });

  test('player is touch-sized under the desktop theme, light or dark', () {
    // a phone on its side gets the desktop theme
    final touch = _light.typography.body.sm.fontSize;
    for (final host in [
      ThemeUtils.resolveTheme('zinc', 'none').desktop,
      ThemeUtils.resolveDarkTheme('zinc', 'none').desktop,
    ]) {
      expect(host.typography.body.sm.fontSize, lessThan(touch!));
      expect(PlayerTheme.of(host).typography.body.sm.fontSize, touch);
    }
  });

  testWidgets('pulling the middle down lifts the picture, the sides do not', (
    tester,
  ) async {
    final log = <String>[];
    await _pump(
      tester,
      MobileGestureOverlay(
        vidPr: _vid,
        onPullDown: (
          start: (_) => log.add('start'),
          move: (_) => log.add('move'),
          end: (_) => log.add('end'),
        ),
        child: const SizedBox.expand(),
      ),
      size: const Size(412, 232),
    );
    await tester.dragFrom(const Offset(395, 60), const Offset(0, 90));
    await tester.dragFrom(const Offset(206, 150), const Offset(0, -90));
    expect(log, isEmpty);
    await tester.dragFrom(const Offset(206, 60), const Offset(0, 90));
    expect((log.first, log.last), ('start', 'end'));
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('skip line lies on the dock\'s seek row, at any size', (
    tester,
  ) async {
    const minute = Duration(minutes: 1);
    for (final size in const [Size(915, 412), Size(640, 360)]) {
      await _pump(
        tester,
        Stack(
          fit: StackFit.expand,
          children: [
            PlayerSeekBurst(
              key: ValueKey(size),
              burst: const SeekBurst(forward: true, seconds: 120),
              onDone: () {},
              progress: (from: minute, to: minute * 3, duration: minute * 20),
            ),
          ],
        ),
        size: size,
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('+120s'), findsOneWidget);
      final time = tester.getRect(find.text('03:00'));
      expect(
        time.center.dy,
        closeTo(size.height - kLandscapeDockRow - kLandscapeSeekRow / 2, 1),
      );
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
    }
  });

  testWidgets('double tap skips, further taps on that side add up', (
    tester,
  ) async {
    final c = await _pump(
      tester,
      MobileGestureOverlay(vidPr: _vid, child: const SizedBox.expand()),
    );
    int at() => c.read(_vid).position.inSeconds;
    const right = Offset(800, 200);
    await tester.tapAt(right);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tapAt(right);
    await tester.pump();
    expect(at(), 10);
    // out of the way of the arrows
    expect(c.read(_vid).showControls, isFalse);
    for (final total in [20, 30]) {
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tapAt(right);
      await tester.pump();
      expect(at(), total);
      expect(find.text('+${total}s'), findsOneWidget);
    }
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    expect(find.byType(PlayerSeekBurst), findsNothing);

    // never before the start
    const left = Offset(100, 200);
    await tester.tapAt(left);
    await tester.pump(const Duration(milliseconds: 80));
    for (var i = 0; i < 5; i++) {
      await tester.tapAt(left);
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(at(), 0);
    await tester.pump(const Duration(seconds: 5));
  });

  group('hold for 3x', () {
    Widget surface() =>
        MobileGestureOverlay(vidPr: _vid, child: const SizedBox.expand());

    testWidgets('a tap leaves the speed alone', (tester) async {
      final c = await _pump(tester, surface());
      await tester.tap(find.byType(MobileGestureOverlay));
      await tester.pump(const Duration(milliseconds: 400));
      expect(c.read(_vid).speed, 1.5);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('release goes back to the chosen speed', (tester) async {
      final c = await _pump(tester, surface());
      final hold = await tester.startGesture(const Offset(400, 200));
      await tester.pump(const Duration(milliseconds: 600));
      expect(c.read(_vid).speed, 3);
      expect(find.widgetWithText(PlayerHud, '3x'), findsOneWidget);
      await hold.up();
      await tester.pump();
      expect(c.read(_vid).speed, 1.5);
      expect(find.byType(PlayerHud), findsNothing);
    });
  });

  testWidgets('lock leaves only the pill, the pill unlocks', (tester) async {
    final c = await _pump(tester, _landscape());
    c.read(_vid.notifier).setLocked(true);
    await tester.pumpAndSettle();
    expect(c.read(_vid).locked, isTrue);
    expect(find.byType(PlayerPlayPauseDisc), findsNothing);
    await tester.tap(find.byIcon(FLucideIcons.lockOpen));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(c.read(_vid).locked, isFalse);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('landscape: play disc centred beside a cutout', (tester) async {
    await _pump(tester, _landscape(), padding: const EdgeInsets.only(left: 40));
    final disc = find.byType(PlayerPlayPauseDisc);
    expect(disc, findsOneWidget);
    // on the picture's middle, not the safe area's
    expect(tester.getCenter(disc), const Offset(457.5, 206));
    expect(find.byIcon(FLucideIcons.play).evaluate().length, lessThan(2));
  });

  testWidgets('landscape 640x360: fits, 44 targets, edges line up', (
    tester,
  ) async {
    await _pump(
      tester,
      _landscape(),
      size: const Size(640, 360),
      padding: const EdgeInsets.only(right: 32),
    );
    expect(tester.takeException(), isNull);
    for (final type in [PlayerCircleButton, PlayerMetaChip, PlayerSkipButton]) {
      for (final e in find.byType(type).evaluate()) {
        expect(e.size!.height, greaterThanOrEqualTo(44), reason: '$type');
      }
    }
    expect(
      tester.getTopLeft(find.byType(PlayerMetaChip).first).dx,
      tester.getTopLeft(find.byType(PlayerTime).first).dx,
    );
  });

  for (final width in [320.0, 412.0]) {
    testWidgets('portrait $width: fits, play in the middle', (tester) async {
      final size = Size(width, width * 9 / 16);
      await _pump(tester, _portrait(), size: size);
      expect(tester.takeException(), isNull);
      expect(
        tester.getCenter(find.byType(PlayerPlayPauseDisc)),
        size.center(Offset.zero),
      );
    });

    testWidgets('portrait $width: error card fits under a live back', (
      tester,
    ) async {
      var backs = 0;
      await _pump(
        tester,
        WatchStageCanvas(
          title: 'Show',
          episodeName: 'Episode 1',
          onBack: () => backs++,
          stage: WatchStage(
            meta: _meta,
            episode: 'Episode 1',
            step: .source,
            mirrors: [
              pb.ExtensionMirrorGroup(
                mirrors: [pb.ExtensionMirror(name: 'A', url: 'https://x/a')],
              ),
            ],
            failure: const WatchFailure(.video, message: '403'),
            actions: (onRetry: () {}, onMirror: (_) {}),
          ),
        ),
        size: Size(width, width * 9 / 16),
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byIcon(FLucideIcons.chevronLeft));
      expect(backs, 1);
      await tester.pump(const Duration(seconds: 4));
    });
  }

  testWidgets('video ink reads on black in a light app theme', (tester) async {
    expect(_light.colors.brightness, Brightness.light);
    final colors = PlayerTheme.of(_light).colors;
    const black = Color(0xFF000000);
    expect(contrastRatio(colors.foreground, black), greaterThan(4.5));
    expect(contrastRatio(colors.primary, black), greaterThan(4.5));
    await _pump(tester, _portrait(), size: const Size(412, 232));
    final time = tester.widget<Text>(find.textContaining('00:00').first);
    expect(contrastRatio(time.style!.color!, black), greaterThan(4.5));
  });

  testWidgets('fullscreen panel: hides the chrome, a tap beside it closes', (
    tester,
  ) async {
    final c = await _pump(
      tester,
      WatchVideoViewport(
        vidPr: _vid,
        epProvider: _ep,
        meta: _meta,
        title: 'Show',
        episodeName: 'Episode 1',
        videoType: '',
        fullscreen: true,
        onToggleFullscreen: () {},
        onClose: () {},
      ),
    );
    final player = c.read(_vid.notifier);
    player.setShowControls(true);
    player.openSettings(0);
    await tester.pump(const Duration(milliseconds: 400));
    final chrome = tester.widget<AnimatedOpacity>(
      find
          .ancestor(
            of: find.byType(MobileLandscapeControls),
            matching: find.byType(AnimatedOpacity),
          )
          .first,
    );
    expect(chrome.opacity, 0);
    await tester.tapAt(const Offset(200, 200));
    await tester.pump();
    expect(c.read(_vid).showSettings, isFalse);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('loading picture until the video moves; an error fits, with a '
      'way back', (tester) async {
    var closed = 0;
    final c = await _pump(
      tester,
      Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          // phone height; wider, the test font is
          width: 640,
          height: 202,
          child: WatchVideoViewport(
            vidPr: _vid,
            epProvider: _ep,
            meta: _meta,
            title: 'Show',
            episodeName: 'Episode 1',
            videoType: '',
            fullscreen: false,
            onToggleFullscreen: () {},
            onClose: () => closed++,
          ),
        ),
      ),
    );
    final player = c.read(_vid.notifier) as _Player;
    expect(find.byType(WatchStage), findsOneWidget);

    player.fail('invalid or unsupported media');
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    expect(find.text('common.retry'), findsOneWidget);
    await tester.tapAt(const Offset(24, 24));
    await tester.pump(const Duration(milliseconds: 400));
    expect(closed, 1);

    player.clearPlayerError();
    player.seek(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(WatchStage), findsNothing);
  });

  testWidgets('a download that is gone is streamed, no error shown', (
    tester,
  ) async {
    var streamed = 0;
    final c = await _pump(
      tester,
      WatchVideoViewport(
        vidPr: _vid,
        epProvider: _ep,
        meta: _meta,
        title: 'Show',
        episodeName: 'Episode 1',
        videoType: '',
        fullscreen: false,
        onToggleFullscreen: () {},
        onClose: () {},
        actions: (onRetry: () => streamed++, onMirror: (_) {}),
      ),
      player: _GonePlayer.new,
    );
    (c.read(_vid.notifier) as _Player).fail('no such file');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(streamed, 1);
    expect(find.byIcon(FLucideIcons.circleAlert), findsNothing);
    expect(find.text('common.retry'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('landscape: subtitles open without a track, tabs switch', (
    tester,
  ) async {
    final c = await _pump(
      tester,
      WatchVideoViewport(
        vidPr: _vid,
        epProvider: _ep,
        meta: _meta,
        title: 'Show',
        episodeName: 'Episode 1',
        videoType: '',
        fullscreen: true,
        onToggleFullscreen: () {},
        onClose: () {},
        surface: const SizedBox(),
      ),
    );
    c.read(_vid.notifier).setShowControls(true);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(
      find.descendant(
        of: find.byType(MobileLandscapeControls),
        matching: find.text('CC'),
      ),
    );
    // at once: no wait for a double tap
    expect(c.read(_vid).showSettings, isTrue);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('watch.no_subtitles'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(SideSettingsMenu),
        matching: find.byIcon(FLucideIcons.gauge),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(c.read(_vid).settingsTab, 3);
    expect(find.text('0.25x'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('playing bars move, and rest while paused', (tester) async {
    Future<List<double>> heights({required bool playing}) async {
      await tester.pumpWidget(
        FTheme(
          data: _light,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: EqBarsPlayback(playing: playing, child: const EqBars()),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 50));
      final canvas = _Bars();
      final paint = tester.widget<CustomPaint>(
        find.descendant(
          of: find.byType(EqBars),
          matching: find.byType(CustomPaint),
        ),
      );
      paint.painter!.paint(canvas, const Size(20, 16));
      return canvas.heights;
    }

    final one = await heights(playing: true);
    final two = await heights(playing: true);
    expect(one.toSet(), hasLength(3), reason: 'each bar on its own beat');
    expect(two, isNot(one));
    final rest = await heights(playing: false);
    expect(rest.toSet(), hasLength(3), reason: 'not three dots');
    expect(await heights(playing: false), rest, reason: 'standing still');
    expect(tester.binding.hasScheduledFrame, isFalse, reason: 'no idle ticks');
  });

  testWidgets('page opens on the playing episode', (tester) async {
    final params = _params(selected: 39, count: 50);
    await _pump(
      tester,
      WatchContentBody(param: params, epProvider: episodeProvider(params)),
      // the test font is twice as wide
      size: const Size(900, 1000),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    final row = tester.getRect(find.byType(EqBars));
    expect(row.top, greaterThan(0));
    expect(row.bottom, lessThan(1000));
  });

  testWidgets('tablet: title and description apart from the episodes', (
    tester,
  ) async {
    final params = _params(count: 12);
    Future<void> show(WatchPart part) => _pump(
      tester,
      WatchContentBody(
        param: params,
        epProvider: episodeProvider(params),
        part: part,
      ),
      size: const Size(900, 1000),
    );

    await show(WatchPart.about);
    expect(find.text('Show'), findsOneWidget);
    expect(find.byType(EpisodeList), findsNothing);
    expect(find.byType(WatchUpNext).hitTestable(), findsNothing);
    expect(find.byType(FTabs), findsNothing);

    await show(WatchPart.episodes);
    expect(find.byType(EpisodeList), findsOneWidget);
    expect(find.byType(WatchUpNext), findsOneWidget);
    expect(find.text('Show'), findsNothing);
    expect(find.byType(FTabs), findsNothing);
  });

  testWidgets('leaving fullscreen: the page starts at its title', (
    tester,
  ) async {
    final params = _params(count: 12);
    // built while the screen is still turned
    await _pump(
      tester,
      WatchContentBody(param: params, epProvider: episodeProvider(params)),
      size: const Size(900, 300),
    );
    await tester.pump();
    tester.view.physicalSize = const Size(900, 1400);
    await tester.pump();
    await tester.pump();
    expect(tester.getTopLeft(find.text('Show')).dy, greaterThanOrEqualTo(0));
  });

  testWidgets('sharpening picked in the player is not stored', (tester) async {
    MiruSettings.seedDefaultsForTest();
    await _pump(
      tester,
      PlayerSettingsTabs(
        vidPr: _vid,
        epProvider: _ep,
        meta: _meta,
        onClose: () {},
        initialTab: 1,
      ),
      size: const Size(412, 800),
    );
    await tester.pumpAndSettle();
    final medium = find.widgetWithText(
      FTile,
      'settings.player.upscale.medium.name'.i18n,
    );
    await tester.tap(medium);
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: medium, matching: find.byIcon(FLucideIcons.check)),
      findsOneWidget,
    );
    expect(MiruSettings.getSetting<String>(SettingKey.playerUpscale), 'off');
  });

  testWidgets('speed pane checks the current speed only', (tester) async {
    await _pump(
      tester,
      PlayerSettingsTabs(
        vidPr: _vid,
        epProvider: _ep,
        meta: _meta,
        onClose: () {},
        initialTab: 99,
      ),
      size: const Size(412, 800),
    );
    await tester.pumpAndSettle();
    final check = find.byIcon(FLucideIcons.check);
    expect(check, findsOneWidget);
    expect(
      find.ancestor(of: check, matching: find.widgetWithText(FTile, '1.5x')),
      findsOneWidget,
    );
  });
}
