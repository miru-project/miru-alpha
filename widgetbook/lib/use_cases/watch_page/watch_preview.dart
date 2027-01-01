/// The watch page as a phone shows it: dark theme, yellow accent, a real
/// picture under the chrome, long names, progress, the cutout inset. For
/// judging the design; the sibling files mirror states one widget at a time.
library;

// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart'
    as pb;
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/provider/watch/epidsode_provider.dart';
import 'package:miru_alpha/provider/watch/video_player_provider.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_canvas_frame.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_content_body.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_stage.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_stage_canvas.dart';
import 'package:miru_alpha/utils/watch/watch_failure.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_video_viewport.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/side_settings_menu.dart';
import 'package:miru_alpha/utils/core/episode_label.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/theme.dart';
// ignore: depend_on_referenced_packages
import 'package:video_player/video_player.dart';
import 'package:widgetbook/widgetbook.dart';

import '../mobile_content/mobile_page_harness.dart';

const _show =
    'Reborn as a Space Mercenary: I Woke Up Piloting the Strongest Starship!';
const _names = [
  'Ep 1: First Space Colony Visit',
  'Ep 2: Mimi the Girl',
  'Ep 3: Elma',
  'Ep 4: A New Daily Life',
  'Ep 5: The Singing Crystal',
  'Ep 6: The Arein System',
  'Ep 7: The Pirate-Hunting Unit',
  'Ep 8: A Very Long Episode Name That Has To Give Way Somewhere',
  'Ep 9: Homecoming',
  'Ep 10: The Count',
  'Ep 11: To the Stars',
];

final _params = _paramsOf(1);
final _seasons = _paramsOf(3);

WatchParams _paramsOf(int groups) => WatchParams(
  meta: videoMeta,
  type: ExtensionType.bangumi,
  url: 'https://example.com/show/3',
  selectedGroupIndex: 0,
  selectedEpisodeIndex: 2,
  name: _show,
  detailImageUrl: '',
  detailUrl: 'https://example.com/show',
  savePath: null,
  epGroup: [
    for (var g = 1; g <= groups; g++)
      ExtensionEpisodeGroup(
        title: 'Season $g',
        urls: [
          for (final (i, n) in _names.indexed)
            ExtensionEpisode(name: n, url: 'https://example.com/show/${i + 1}'),
        ],
      ),
  ],
);

class _History extends HistoryPageNotifier {
  @override
  HistoryPageState build() {
    History row(int i, int progress) => History(
      package: videoMeta.packageName,
      url: 'https://example.com/show/${i + 1}',
      detailUrl: 'https://example.com/show',
      type: 'bangumi',
      episodeGroupId: 0,
      episodeId: i,
      title: _show,
      episodeTitle: _names[i],
      progress: progress,
      totalProgress: 1446,
      date: DateTime(2026, 12, 25),
    );
    final rows = [row(0, 1446), row(1, 1446), row(2, 512)];
    return HistoryPageState(history: rows, filteredHistory: rows);
  }
}

class _Player extends VideoPlayerNotifier {
  _Player(this.initial);
  final VideoPlayerTickState initial;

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
    vidController = VideoPlayerController.networkUrl(
      Uri.parse('https://x/1080'),
    );
    return initial;
  }

  @override
  void setSpeed(double speed) => state = state.copyWith(speed: speed);
  @override
  void seek(Duration position) => state = state.copyWith(position: position);
  @override
  void playOrPause() => state = state.copyWith(isPlaying: !state.isPlaying);
}

VideoPlayerTickState _tick({
  bool controls = true,
  bool panel = false,
  int tab = 0,
  bool locked = false,
  String? error,
  bool subtitles = false,
}) => VideoPlayerTickState(
  isPlaying: true,
  // zero would show the buffering ring; a real one needs the engine for the
  // brightness effect, which only the gesture layer asks for
  duration: const Duration(minutes: 24, seconds: 6),
  position: const Duration(minutes: 8, seconds: 32),
  bufferedRange: [DurationRange(Duration.zero, const Duration(minutes: 13))],
  qualityMap: const {
    '1080p': 'https://x/1080',
    '720p': 'https://x/720',
    '480p': 'https://x/480',
  },
  subtitlesRaw: subtitles
      ? [
          for (final (t, l) in const [
            ('English', 'en'),
            ('繁體中文', 'zh'),
            ('日本語', 'ja'),
          ])
            pb.ExtensionBangumiWatchSubtitle(
              title: t,
              language: l,
              url: 'https://x/$l',
            ),
        ]
      : const [],
  showControls: controls,
  showSettings: panel,
  settingsTab: tab,
  locked: locked,
  playerError: error,
);

class _Stage extends StatefulWidget {
  const _Stage({
    super.key,
    required this.tick,
    required this.child,
    this.landscape = false,
    this.light = false,
  });

  final VideoPlayerTickState tick;
  final Widget child;
  final bool landscape;
  final bool light;

  @override
  State<_Stage> createState() => _StageState();
}

class _StageState extends State<_Stage> {
  late final _container = ProviderContainer(
    overrides: [
      _vid.overrideWith(() => _Player(widget.tick)),
      episodeProvider(_params).overrideWith(FakeEpisodes.new),
      episodeProvider(_seasons).overrideWith(FakeEpisodes.new),
      historyPageProvider.overrideWith(_History.new),
      favoritePageProvider.overrideWith(FakeFavorites.new),
      downloadProvider.overrideWith(FakeDownloads.new),
    ],
  );

  @override
  void dispose() {
    _container.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => UncontrolledProviderScope(
    // sheets open in the frame's navigator, above the stage's own scope
    container: _container,
    child: MobilePageStage(
      container: _container,
      landscape: widget.landscape,
      builder: (context) => FTheme(
        data:
            (widget.light
                    ? ThemeUtils.resolveTheme('zinc', 'yellow')
                    : ThemeUtils.resolveDarkTheme('zinc', 'yellow'))
                .touch,
        child: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              padding: widget.landscape
                  ? const EdgeInsets.only(left: 36)
                  : const EdgeInsets.only(top: 36, bottom: 16),
            ),
            child: ColoredBox(
              color: context.theme.colors.background,
              child: DefaultTextStyle(
                style: context.theme.typography.body.md.copyWith(
                  color: context.theme.colors.foreground,
                ),
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

final _vid = videoPlayerProvider('preview');
final _ep = episodeProvider(_params);

Widget _viewport({required bool fullscreen, String seed = '1039'}) =>
    WatchVideoViewport(
      vidPr: _vid,
      epProvider: _ep,
      meta: videoMeta,
      title: _show,
      episodeName: episodeLine(_names[2], '3'),
      videoType: '',
      fullscreen: fullscreen,
      onToggleFullscreen: () {},
      onClose: () {},
      autoRotate: seed == '1036',
      onToggleAutoRotate: () {},
      surface: Image.network(
        'https://picsum.photos/id/$seed/1280/720',
        fit: BoxFit.cover,
      ),
    );

Widget _page({String seed = '1039', WatchParams? params}) => Column(
  children: [
    WatchCanvasFrame(child: _viewport(fullscreen: false, seed: seed)),
    Expanded(
      child: WatchContentBody(
        param: params ?? _params,
        epProvider: params == null ? _ep : episodeProvider(params),
      ),
    ),
  ],
);

class _SheetOpener extends StatefulWidget {
  const _SheetOpener({this.tab = 0});

  final int tab;

  @override
  State<_SheetOpener> createState() => _SheetOpenerState();
}

class _SheetOpenerState extends State<_SheetOpener> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showPlayerSettingsSheet(
        context,
        vidPr: _vid,
        epProvider: _ep,
        meta: videoMeta,
        initialTab: widget.tab,
      );
    });
  }

  @override
  Widget build(BuildContext context) => _page();
}

List<WidgetbookComponent> buildWatchPreviewComponents() {
  MiruSettings.seedDefaultsForTest();
  WidgetbookUseCase story(String name, Widget Function() build) =>
      WidgetbookUseCase(name: name, builder: (_) => build());
  return [
    WidgetbookComponent(
      name: 'Preview',
      useCases: [
        story(
          'portrait-controls',
          () => _Stage(key: UniqueKey(), tick: _tick(), child: _page()),
        ),
        story(
          'portrait-bright',
          () => _Stage(
            key: UniqueKey(),
            tick: _tick(),
            child: _page(seed: '1036'),
          ),
        ),
        story(
          'portrait-idle',
          () => _Stage(
            key: UniqueKey(),
            tick: _tick(controls: false),
            child: _page(),
          ),
        ),
        story(
          'portrait-light',
          () => _Stage(
            key: UniqueKey(),
            light: true,
            tick: _tick(),
            child: _page(),
          ),
        ),
        story(
          'portrait-sheet',
          () => _Stage(
            key: UniqueKey(),
            tick: _tick(),
            child: const _SheetOpener(),
          ),
        ),
        for (final (name, child) in [
          ('portrait-subtitle', const _SheetOpener(tab: 1)),
          ('portrait-speed', const _SheetOpener(tab: 2)),
          ('portrait-seasons', _page(params: _seasons)),
        ])
          story(
            name,
            () => _Stage(
              key: UniqueKey(),
              tick: _tick(subtitles: true),
              child: child,
            ),
          ),
        story(
          'portrait-loading',
          () => _Stage(
            key: UniqueKey(),
            tick: _tick(),
            child: WatchPendingPage(
              param: _params,
              epProvider: _ep,
              onBack: () {},
              stage: _pendingStage(null),
            ),
          ),
        ),
        story(
          'portrait-error',
          () => _Stage(
            key: UniqueKey(),
            tick: _tick(),
            child: WatchPendingPage(
              param: _params,
              epProvider: _ep,
              onBack: () {},
              stage: _pendingStage(
                WatchFailure.of(
                  StateError('extension bridge: request timed out'),
                ),
              ),
            ),
          ),
        ),
        for (final (name, tick, seed) in [
          ('landscape-controls', _tick(subtitles: true), '1039'),
          ('landscape-bright', _tick(), '1036'),
          ('landscape-panel', _tick(panel: true), '1039'),
          ('landscape-quality', _tick(panel: true, tab: 1), '1039'),
          ('landscape-locked', _tick(locked: true), '1039'),
          ('landscape-error', _tick(error: '403 Forbidden'), '1039'),
        ])
          story(
            name,
            () => _Stage(
              key: UniqueKey(),
              landscape: true,
              tick: tick,
              child: _viewport(fullscreen: true, seed: seed),
            ),
          ),
      ],
    ),
  ];
}

WatchStage _pendingStage(WatchFailure? failure) => WatchStage(
  meta: _params.meta,
  episode: 'Episode 1',
  step: .extension,
  failure: failure,
  actions: (onRetry: () {}, onMirror: null),
);
