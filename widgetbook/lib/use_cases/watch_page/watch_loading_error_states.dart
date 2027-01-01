/// Loading and failing: the stage on every layout, and the rows below it.
library;

import 'dart:async';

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
import 'package:miru_alpha/ui/features/detail/widget/episode/mobile_detail_tile.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_header_section.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_stage.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_stage_canvas.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_video_viewport.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/theme/theme.dart';
import 'package:miru_alpha/utils/watch/watch_failure.dart';
// ignore: depend_on_referenced_packages
import 'package:video_player/video_player.dart';
import 'package:widgetbook/widgetbook.dart';

import '../use_case_harness.dart';

const _url = 'https://example.com/daemons';

/// The mirrored-from-tests components of the loading / error states test.
List<WidgetbookComponent> buildLoadingErrorStateComponents() => [
  WidgetbookComponent(
    name: 'WatchStage',
    useCases: [
      // the whole way, on a loop; Retry starts it over
      for (final flow in _Flow.values)
        for (final layout in _Layout.values)
          WidgetbookUseCase(
            name: '${layout.name} · ${flow.label}',
            builder: (_) {
              final demo = _FlowDemo(flow: flow, layout: layout);
              return switch (layout) {
                .phone => PhoneFrame(rail: false, forceDark: true, child: demo),
                .landscape => _Canvas(
                  size: const Size(915, 412),
                  touch: true,
                  child: demo,
                ),
                .desktop => _Canvas(
                  size: const Size(1280, 720),
                  touch: false,
                  child: demo,
                ),
              };
            },
          ),
    ],
  ),
  WidgetbookComponent(
    name: 'WatchVideoViewport',
    useCases: [
      // Mounting the overlay queries the volume plugin post-frame; on the
      // catalog desktop shell that answer is absent (same as the test env).
      WidgetbookUseCase(
        name: 'Video-request error card (403) · portrait',
        builder: (context) {
          final vidPr = videoPlayerProvider(_url);
          return PhoneFrame(
            rail: false,
            child: _Scope(
              create: () => ProviderContainer(
                overrides: [vidPr.overrideWith(_FakeErrorVideoPlayer.new)],
              ),
              child: WatchVideoViewport(
                vidPr: vidPr,
                epProvider: episodeProvider(_param()),
                meta: _meta(),
                title: 'Daemons',
                episodeName: 'Ep 1',
                videoType: 'HLS',
                fullscreen: false,
                onToggleFullscreen: () {},
                onClose: () {},
              ),
            ),
          );
        },
      ),
    ],
  ),
  WidgetbookComponent(
    name: 'MobileDetailTile',
    useCases: [
      WidgetbookUseCase(
        name: 'Resolving row · Loading pill, no download',
        builder: (context) => catalogFrame(
          _Scope(
            create: () => ProviderContainer(
              overrides: [downloadProvider.overrideWith(_FakeDownloads.new)],
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: MobileDetailTile(
                item: _episodes(5).first.urls[0],
                idx: 0,
                position: 1,
                selectedGpIndex: 0,
                detail: _detail(),
                meta: _meta(),
                detailUrl: _url,
                detailPr: null,
                history: null,
                status: EpisodeTileStatus.resolving,
              ),
            ),
          ),
        ),
      ),
      WidgetbookUseCase(
        name: 'Failed row · Failed badge + Retry',
        builder: (context) => catalogFrame(
          _Scope(
            create: () => ProviderContainer(
              overrides: [downloadProvider.overrideWith(_FakeDownloads.new)],
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: MobileDetailTile(
                item: _episodes(5).first.urls[0],
                idx: 0,
                position: 1,
                selectedGpIndex: 0,
                detail: _detail(),
                meta: _meta(),
                detailUrl: _url,
                detailPr: null,
                history: null,
                status: EpisodeTileStatus.failed,
                statusDetail: 'Exception: gateway 504',
                onRetry: () {},
              ),
            ),
          ),
        ),
      ),
    ],
  ),
  WidgetbookComponent(
    name: 'WatchHeaderSection',
    useCases: [
      WidgetbookUseCase(
        name: 'statusMeta override · custom status line',
        builder: (context) {
          final param = _param();
          return catalogFrame(
            _Scope(
              create: () => ProviderContainer(
                overrides: [
                  downloadProvider.overrideWith(_FakeDownloads.new),
                  favoritePageProvider.overrideWith(_FakeFavorites.new),
                ],
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: WatchHeaderSection(
                  showTitle: param.name,
                  groupTitle: 'Season 1',
                  episodeIndex: 0,
                  episodeName: 'Episode 1',
                  detail: Detail(
                    title: param.name,
                    detailUrl: param.detailUrl,
                    package: param.meta.packageName,
                  ),
                  meta: param.meta,
                  detailUrl: param.detailUrl,
                  epProvider: episodeProvider(param),
                  statusMeta: const Text('Custom status line'),
                ),
              ),
            ),
          );
        },
      ),
    ],
  ),
];

enum _Layout { phone, landscape, desktop }

/// How it ends, with the servers the source came with.
enum _Flow {
  plays('plays'),
  extensionFails('extension fails'),
  sourceFails('source fails'),
  slow('slow source');

  const _Flow(this.label);

  final String label;

  static const _said = 'media open error, invalid or unsupported media';

  WatchFailure? get failure => switch (this) {
    extensionFails => const WatchFailure(
      .extension,
      message: 'ReferenceError: unpack is not defined',
      trace: '  at watch (example.a.js:16:24(16))',
    ),
    sourceFails => const WatchFailure(
      .video,
      message: _said,
      host: 'cdn.example.com',
      answer: '403 Forbidden',
    ),
    _ => null,
  };
}

class _FlowDemo extends StatefulWidget {
  const _FlowDemo({required this.flow, required this.layout});

  final _Flow flow;
  final _Layout layout;

  @override
  State<_FlowDemo> createState() => _FlowDemoState();
}

class _FlowDemoState extends State<_FlowDemo> {
  /// 0 extension, 1 source, 2 the end
  int _at = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _next();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _next() {
    final wait = switch ((_at, widget.flow)) {
      (0, _) => 2,
      (1, _Flow.slow) => 14,
      (1, _) => 2,
      _ => 5,
    };
    _timer = Timer(Duration(seconds: wait), () {
      if (!mounted) return;
      final skip = _at == 0 && widget.flow == .extensionFails;
      _go(skip ? 2 : (_at + 1) % 3);
    });
  }

  void _go(int at) {
    _timer?.cancel();
    setState(() => _at = at);
    _next();
  }

  @override
  Widget build(BuildContext context) {
    final failure = _at == 2 ? widget.flow.failure : null;
    final plays = _at == 2 && failure == null;
    final stage = WatchStage(
      meta: _meta(),
      episode: 'Episode 1 · Asa and Yuru',
      step: _at == 0 ? .extension : .source,
      failure: failure,
      // known once the extension answered
      mirrors: _at == 0 || widget.flow == .extensionFails
          ? const []
          : otherMirrors(_v2watch(), null),
      actions: (onRetry: () => _go(0), onMirror: (_) => _go(0)),
    );
    final param = _param();
    final page = switch (widget.layout) {
      .desktop => WatchStageWindow(
        stage: stage,
        epProvider: episodeProvider(param),
        onClose: () {},
      ),
      _ => WatchPendingPage(
        param: param,
        epProvider: episodeProvider(param),
        stage: stage,
        fullscreen: widget.layout == .landscape,
        onBack: () {},
      ),
    };
    return _Scope(
      create: () => ProviderContainer(
        overrides: [
          downloadProvider.overrideWith(_FakeDownloads.new),
          historyPageProvider.overrideWith(_FakeHistory.new),
          favoritePageProvider.overrideWith(_FakeFavorites.new),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          page,
          // the picture, where the player takes over
          Align(
            alignment: Alignment.topCenter,
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: plays ? 1 : 0,
                duration: const Duration(milliseconds: 250),
                child: AspectRatio(
                  aspectRatio: widget.layout == .phone
                      ? 16 / 9
                      : widget.layout == .landscape
                      ? 915 / 412
                      : 1280 / 720,
                  child: const ColoredBox(
                    color: Color(0xFF31507A),
                    child: Icon(
                      FLucideIcons.play,
                      size: 48,
                      color: Color(0xFFFFFFFF),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Detail _detail() => Detail(
  title: 'Daemons',
  detailUrl: _url,
  package: 'test.pkg',
  episodes: _episodes(5),
);

/// A phone-sized canvas with an explicit size — the landscape stand-in for
/// [PhoneFrame] (mirrors the tests' setSurfaceSize shapes).
class _Canvas extends StatelessWidget {
  const _Canvas({required this.size, required this.touch, required this.child});

  final Size size;

  /// A finger's sizes, or a mouse's: the catalog's own theme is neither's.
  final bool touch;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final platform = PhoneFrame.platformTheme(context, forceDark: true);
    final theme = touch ? platform.touch : platform.desktop;
    // the app's own switch between the two
    ThemeUtils.mobilePreviewWidth = touch ? size.width : null;
    return Center(
      child: SizedBox(
        width: size.width,
        height: size.height,
        child: FTheme(
          data: theme,
          child: ColoredBox(
            color: theme.colors.background,
            child: ClipRect(child: child),
          ),
        ),
      ),
    );
  }
}

/// Holds one [ProviderContainer] for the use-case's lifetime.
class _Scope extends StatefulWidget {
  const _Scope({required this.create, required this.child});

  /// Builds the use-case's [ProviderContainer] (with its overrides) once.
  final ProviderContainer Function() create;
  final Widget child;

  @override
  State<_Scope> createState() => _ScopeState();
}

class _ScopeState extends State<_Scope> {
  late final ProviderContainer _container = widget.create();

  @override
  void dispose() {
    _container.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      UncontrolledProviderScope(container: _container, child: widget.child);
}

ExtensionMeta _meta() => ExtensionMeta(
  name: 'ExampleA',
  version: '2.0.0',
  author: 't',
  license: 'MIT',
  lang: 'en',
  packageName: 'test.pkg',
  webSite: 'https://example.com',
  description: 'test provider',
  tags: const [],
  api: 'v2',
  type: ExtensionType.bangumi,
);

List<ExtensionEpisodeGroup> _episodes(int count) => [
  ExtensionEpisodeGroup(
    title: 'Season 1',
    urls: [
      for (var i = 1; i <= count; i++)
        ExtensionEpisode(name: 'Episode $i', url: '$_url/ep$i'),
    ],
  ),
];

WatchParams _param() => WatchParams(
  meta: _meta(),
  type: ExtensionType.bangumi,
  url: '$_url/ep1',
  selectedGroupIndex: 0,
  selectedEpisodeIndex: 0,
  name: 'Daemons of the Shadow Realm',
  detailImageUrl: '',
  detailUrl: _url,
  savePath: null,
  epGroup: _episodes(5),
);

pb.ExtensionWatch _v2watch() => pb.ExtensionWatch(
  groups: [
    pb.ExtensionMirrorGroup(
      title: 'Vidsrc',
      mirrors: [
        pb.ExtensionMirror(name: 'Mirror A', url: '$_url/mirror-a'),
        pb.ExtensionMirror(name: 'Mirror B', url: '$_url/mirror-b'),
      ],
    ),
  ],
  defaultGroup: 'Vidsrc',
  defaultIndex: 0,
);

/// [DownloadNotifier] without the database/gRPC init.
class _FakeDownloads extends DownloadNotifier {
  @override
  AsyncValue<DownloadState> build() =>
      AsyncData(DownloadState(history: const [], active: const []));
}

/// [HistoryPageNotifier] without the database.
class _FakeHistory extends HistoryPageNotifier {
  @override
  HistoryPageState build() =>
      HistoryPageState(history: const [], filteredHistory: const []);
}

/// [FavoritePageNotifier] with in-memory add/remove.
class _FakeFavorites extends FavoritePageNotifier {
  @override
  FavoritePageState build() => FavoritePageState(
    favorites: const [],
    favoriteGroups: [],
    filteredFavorites: [],
    selectedFavoriteGroups: [],
  );

  @override
  void addFavorite(Favorite favorite) =>
      state = state.copyWith(favorites: [favorite, ...state.favorites]);

  @override
  Future<bool> deleteFavorite(Favorite favorite) async {
    state = state.copyWith(
      favorites: state.favorites.where((f) => f.id != favorite.id).toList(),
    );
    return true;
  }
}

/// [VideoPlayerNotifier] whose state carries a video-request error (the fvp
/// 403 path) — [changeVideoQuality] records the re-request and clears the
/// error, standing in for a successful re-open.
class _FakeErrorVideoPlayer extends VideoPlayerNotifier {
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
    vidController = VideoPlayerController.networkUrl(Uri.parse(_url));
    // Duration ZERO: the gesture overlay's fvp brightness effect fires
    // whenever duration > 0 and demands MdkVideoPlayerPlatform.
    return VideoPlayerTickState(
      v2watch: pb.ExtensionWatch(
        groups: [
          pb.ExtensionMirrorGroup(
            title: 'S1',
            mirrors: [
              pb.ExtensionMirror(name: 'Mirror A', url: '$_url/mirror-a'),
            ],
          ),
        ],
      ),
      playerError: 'Video muzzle: open failed: 403 Forbidden',
    );
  }

  @override
  Future<void> changeVideoQuality(String url, {bool fromStart = false}) async =>
      state = state.copyWith(clearPlayerError: true);
}
