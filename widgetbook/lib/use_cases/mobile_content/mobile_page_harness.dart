/// Shared harness for the MOBILE CONTENT-page folder: the real
/// `WatchLoadEntry` (manga / novel) and `MobileWatchPage` (video) browsed in
/// their three states — loading, error and content.
///
/// This file carries fixtures and fakes only; one file per content type holds
/// that type's stories (`mobile_manga_page.dart`, `mobile_novel_page.dart`,
/// `mobile_video_page.dart`).
///
/// Every story renders the SHIPPING page from `lib/`: the state IS the page's
/// own `AsyncValue` branch, so the loading story is the app's spinner, the
/// error story is the app's error surface and the content story is the app's
/// reader/player. Only providers are faked.
library;

// The catalog is the readers' visual harness, not production code: it drives
// the same `debug*` seams the widget tests do, and the fakes keep their state
// in private fields the way the app's own notifiers do.
// ignore_for_file: invalid_use_of_visible_for_testing_member
// ignore_for_file: prefer_initializing_formals

import 'dart:async';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart'
    as pb;
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/model/watch_result.dart';
import 'package:miru_alpha/provider/cast/dlna_cast_provider.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/provider/watch/epidsode_provider.dart';
import 'package:miru_alpha/provider/watch/manga_reader_provider.dart';
import 'package:miru_alpha/provider/watch/novel_reader_provider.dart';
import 'package:miru_alpha/ui/features/watch/load_entry.dart';
import 'package:miru_alpha/ui/features/watch/mobile_watch_page.dart';
import 'package:miru_alpha/utils/http/request.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:widgetbook/widgetbook.dart';

import '../../catalog_image_proxy.dart';
import '../use_case_harness.dart';

/// The three states every content page is browsed in.
enum MobilePageState {
  loading('Loading'),
  error('Error'),
  content('Content');

  const MobilePageState(this.label);

  final String label;
}

// ---------------------------------------------------------------------------
// Fixtures
// ---------------------------------------------------------------------------

final ExtensionMeta mangaMeta = ExtensionMeta(
  name: 'Sakura Scans',
  version: '1.4.0',
  author: 'catalog',
  license: 'MIT',
  lang: 'en',
  packageName: 'catalog.manga',
  webSite: 'https://example.com',
  description: 'Chapter pages for the catalog fixture.',
  tags: const ['manga'],
  api: 'v2',
  type: ExtensionType.manga,
);

final ExtensionMeta novelMeta = ExtensionMeta(
  name: 'Fable Library',
  version: '2.0.1',
  author: 'catalog',
  license: 'MIT',
  lang: 'en',
  packageName: 'catalog.novel',
  webSite: 'https://example.com',
  description: 'Chapter text for the catalog fixture.',
  tags: const ['fiction'],
  api: 'v2',
  type: ExtensionType.fikushon,
);

final ExtensionMeta videoMeta = ExtensionMeta(
  name: 'AnimePahe',
  version: '2.4.0',
  author: 'catalog',
  license: 'MIT',
  lang: 'en',
  packageName: 'catalog.bangumi',
  webSite: 'https://example.com',
  description: 'Episodes for the catalog fixture.',
  tags: const ['anime'],
  api: 'v2',
  type: ExtensionType.bangumi,
);

List<ExtensionEpisode> catalogEpisodes(String prefix) => [
  for (var i = 1; i <= 8; i++)
    ExtensionEpisode(name: '$prefix $i', url: 'https://example.com/show/$i'),
];

WatchParams _paramFor(ExtensionMeta meta, String title, String prefix) =>
    WatchParams(
      meta: meta,
      type: meta.type,
      url: videoEpisodeUrl,
      selectedGroupIndex: 0,
      selectedEpisodeIndex: 0,
      name: title,
      detailImageUrl: '',
      detailUrl: 'https://example.com/show',
      savePath: null,
      epGroup: [
        ExtensionEpisodeGroup(title: 'Season 1', urls: catalogEpisodes(prefix)),
      ],
    );

WatchParams mangaParams() => _paramFor(mangaMeta, 'The Shadow Gate', 'Chapter');

WatchParams novelParams() =>
    _paramFor(novelMeta, 'The Lantern Keeper', 'Chapter');

WatchParams videoParams() =>
    _paramFor(videoMeta, 'Daemons of the Shadow Realm', 'Episode');

/// One manga chapter: seeded picsum pages at the reader's page aspect.
///
/// Every page of a chapter has to share one aspect ratio, or the webtoon strip
/// reflows when the next page lands — so the size is pinned (800x1200), only
/// the seed varies. The URLs ride the catalog's loopback proxy exactly like a
/// real extension's page URLs ride the app's core proxy.
List<String> mangaChapterUrls({int pages = 4}) => [
  for (var i = 1; i <= pages; i++)
    'https://picsum.photos/seed/miru-manga-$i/800/1200',
];

/// The novel's synthetic chapter: prose, one quotation, one embedded image.
List<String> novelChapter({int paragraphs = 26}) => [
  for (var i = 0; i < paragraphs; i++)
    'Paragraph ${i + 1}. The harbour was quiet that night, and the lantern kept '
        'its slow circle of light over the water while the keeper wrote the '
        'last entry of the season into the log.',
  '> A note, pressed flat between two pages: the tide turns at four. Do not '
      'wait for me.',
  'https://picsum.photos/seed/miru-novel/800/600',
  'The tide did turn at four. Nobody came, and the lamp was trimmed twice '
      'before the harbour filled with the grey of morning.',
];

// ---------------------------------------------------------------------------
// Fakes
// ---------------------------------------------------------------------------

/// The one watch session, pinned to one of the page's `AsyncValue` branches.
///
/// `build()` returns that branch; `load` / `retry` are the shell's own calls
/// and are counted, so a story shows the page reacting to a real request
/// without a backend.
class FakeWatchSession extends WatchSession {
  FakeWatchSession(
    this.branch, {
    WatchResult? result,
    Object? error,
    StackTrace? trace,
  }) : _result = result,
       _error = error,
       _trace = trace;

  final MobilePageState branch;
  final WatchResult? _result;
  final Object? _error;
  final StackTrace? _trace;

  int loadCount = 0;
  int retryCount = 0;

  @override
  AsyncValue<WatchResult> build() => switch (branch) {
    MobilePageState.loading => const AsyncLoading(),
    MobilePageState.error => AsyncError(
      _error ?? StateError('watch request failed'),
      _trace ?? StackTrace.current,
    ),
    MobilePageState.content => AsyncData(_result!),
  };

  @override
  Future<void> load({
    required String watchUrl,
    required String detailUrl,
    required ExtensionMeta meta,
    String? mirrorUrl,
  }) async => loadCount++;

  @override
  Future<void> retry() async => retryCount++;
}

/// Episodes without the backend-backed history writes.
class FakeEpisodes extends EpisodeNotifier {
  /// Every history write the page attempted, in order.
  final List<({int progress, int totalProgress})> saved = [];

  @override
  Future<void> Function() prepareHistorySave({
    required int progress,
    required int totalProgress,
    int? episodeIndex,
  }) {
    saved.add((progress: progress, totalProgress: totalProgress));
    return () async {};
  }
}

class FakeHistory extends HistoryPageNotifier {
  @override
  HistoryPageState build() =>
      HistoryPageState(history: const [], filteredHistory: const []);
}

class FakeFavorites extends FavoritePageNotifier {
  @override
  FavoritePageState build() => FavoritePageState(
    favorites: const [],
    filteredFavorites: const [],
    favoriteGroups: [],
    selectedFavoriteGroups: [],
  );
}

class FakeDownloads extends DownloadNotifier {
  @override
  AsyncValue<DownloadState> build() =>
      AsyncData(DownloadState(history: const [], active: const []));
}

/// The cast session without a network: the pages only call `reset()`.
class FakeCast extends DlnaCast {
  @override
  DlnaCastState build() => const DlnaCastState();

  @override
  void reset() {}
}

// ---------------------------------------------------------------------------
// Reader fixtures
// ---------------------------------------------------------------------------

/// Pins the readers' persisted display defaults, the way the app opens them.
void pinReaderDefaults() {
  // The pages read settings synchronously; an unseeded store throws
  // "Setting <key> not found" from `getSettingSync`, which surfaces as a
  // provider in error state instead of a page.
  MiruSettings.seedDefaults();
  void pin(String key, Object value) =>
      MiruSettings.setSettingSync(key, '$value');
  pin(SettingKey.mangaReadingMode, 'standard');
  pin(SettingKey.mangaFitMode, 'fitWidth');
  pin(SettingKey.mangaCanvasBackground, 'black');
  pin(SettingKey.mangaBrightnessMode, 'auto');
  pin(SettingKey.mangaBrightness, '100');
  pin(SettingKey.mangaPageGap, '0');
  pin(SettingKey.mangaInvertColors, 'false');
  pin(SettingKey.mangaKeepScreenOn, 'true');
  pin(SettingKey.mangaTapToTurnPage, 'true');
  pin(SettingKey.novelReadingMode, 'webToon');
  pin(SettingKey.novelTheme, 'midnight');
  pin(SettingKey.novelFontSize, '18');
}

/// A chapter fetcher that never answers.
///
/// A reader's loading tile is produced by an in-flight adjacent fetch, so the
/// content story holds the request instead of resolving it — the state a user
/// sees while the next chapter is on the wire. The chapter it points at is
/// still named in the tile, which is what the story browses.
class PendingChapterFetcher {
  int calls = 0;

  Future<List<String>?> call(String url) {
    calls++;
    return Completer<List<String>?>().future;
  }
}

/// Drives the MANGA content story into the app's own chapter-loading tile.
///
/// The tile only appears after the infinite webtoon's overscroll trigger, and
/// a cursor cannot scroll a catalog canvas — so the story calls the same
/// public entry the gesture does: switch to the continuous mode the window
/// needs, then report an overscroll past the last page. The neighbour chapter
/// is appended with `items: null` while [fetcher] holds the request, which is
/// the producer's own `_ensureAdjacent` state.
void seedMangaLoadingChapter(
  ProviderContainer container,
  PendingChapterFetcher fetcher,
) {
  final reader = container.read(mangaReaderProvider.notifier);
  reader.debugChapterFetcher = fetcher.call;
  reader.changeReadMode(MangaReadMode.webToon);
  reader.onWebtoonOverscroll(1);
}

/// The novel's window chains chapters through the same overscroll path, so its
/// content story takes the same two steps.
void seedNovelLoadingChapter(
  ProviderContainer container,
  PendingChapterFetcher fetcher,
) {
  final reader = container.read(novelReaderProvider.notifier);
  reader.debugChapterFetcher = fetcher.call;
  reader.changeReadMode(NovelReadMode.webToon);
  reader.debugLoadAdjacent();
}

// ---------------------------------------------------------------------------
// Containers and the story frame
// ---------------------------------------------------------------------------

/// The episode URL every fixture episode points at.
const String videoEpisodeUrl = 'https://example.com/show/1';

/// The stream the video story plays: the public HLS test stream the repo's
/// download e2e test already pins (multi-variant master, so the player's
/// resolve + quality-map path runs for real).
const String demoStreamUrl =
    'https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8';

/// Points `MiruRequest` at the catalog's loopback proxy once, so the reader
/// pages' images resolve (`MobileMangaLoading` -> `ImageWidget` -> proxy).
///
/// In the catalog the proxy is already running (`main` starts it); a bare
/// test host has to bind it here.
void _ensureImageProxy() {
  try {
    MiruRequest.proxyUrl('https://example.com/p.png');
  } on Error {
    unawaited(ensureCatalogImageProxy());
  }
}

/// Builds the container a content-page story runs on.
ProviderContainer mobilePageContainer({
  required MobilePageState page,
  required WatchParams params,
  required WatchResult content,
  Object? error,
}) {
  pinReaderDefaults();
  _ensureImageProxy();
  return ProviderContainer(
    overrides: [
      watchSessionProvider.overrideWith(
        () => FakeWatchSession(
          page,
          result: content,
          error: error,
          trace: error == null ? null : StackTrace.current,
        ),
      ),
      episodeProvider(params).overrideWith(FakeEpisodes.new),
      historyPageProvider.overrideWith(FakeHistory.new),
      favoritePageProvider.overrideWith(FakeFavorites.new),
      downloadProvider.overrideWith(FakeDownloads.new),
      dlnaCastProvider.overrideWith(FakeCast.new),
    ],
  );
}

/// The watch result a video page resolves: one episode pointing at
/// [demoStreamUrl].
///
/// The demo is the public HLS test stream the repo's own
/// `test/utils/download/dlna_e2e_test.dart` pins, so the story exercises the
/// shipping path end to end — master playlist resolve, variant collapse,
/// quality map, then real playback.
WatchResult videoContent() => WatchResult(
  data: pb.ExtensionBangumiWatch(type: 'hls', url: demoStreamUrl),
);

/// The watch result a manga page resolves: one chapter of page art.
WatchResult mangaContent({int pages = 4}) => WatchResult(
  data: pb.ExtensionMangaWatch(urls: mangaChapterUrls(pages: pages)),
);

/// The watch result a novel page resolves: one chapter of prose.
WatchResult novelContent() =>
    WatchResult(data: pb.ExtensionFikushonWatch(content: novelChapter()));

/// Mounts one page at the phone surface and owns its container.
///
/// [script] runs one event-loop turn after the first frame — by then the
/// page's own effects (its session open, its reader entry) have landed, the
/// same ordering a live navigation has.
class MobilePageStage extends StatefulWidget {
  const MobilePageStage({
    super.key,
    required this.container,
    required this.builder,
    this.landscape = false,
    this.script,
  });

  final ProviderContainer container;
  final WidgetBuilder builder;
  final bool landscape;
  final void Function(ProviderContainer container)? script;

  @override
  State<MobilePageStage> createState() => _MobilePageStageState();
}

class _MobilePageStageState extends State<MobilePageStage> {
  @override
  void initState() {
    super.initState();
    final script = widget.script;
    if (script == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>(() {
        if (!mounted) return;
        script(widget.container);
      });
    });
  }

  @override
  void dispose() {
    widget.container.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The workbench slot is shorter than a phone, so the frame is scaled to
    // fit instead of being cut off mid-page (its own MediaQuery still reports
    // the real 412x915 surface, so the page lays out as it does in the app).
    return FittedBox(
      fit: BoxFit.contain,
      child: PhoneFrame(
        rail: false,
        width: widget.landscape ? 915 : 412,
        height: widget.landscape ? 412 : 915,
        // The app hosts every page under Material localizations; the novel's
        // prose `SelectionArea` asserts without them, and the catalog root
        // does not supply a MaterialApp inside the workbench.
        child: Localizations(
          locale: const Locale('en'),
          delegates: const [
            DefaultMaterialLocalizations.delegate,
            DefaultWidgetsLocalizations.delegate,
          ],
          child: UncontrolledProviderScope(
            container: widget.container,
            child: Builder(builder: widget.builder),
          ),
        ),
      ),
    );
  }
}

/// The `/watch` entry: `MobileWatchPage` for video, `WatchLoadEntry` for the
/// two readers — the pages the route mounts by media type.
Widget watchEntry(WatchParams params) => switch (params.type) {
  ExtensionType.bangumi => MobileWatchPage(param: params),
  _ => WatchLoadEntry(param: params),
};

/// One use-case per state for one content type.
List<WidgetbookUseCase> mobilePageUseCases({
  required String subject,
  required WatchParams Function() params,
  required WatchResult Function() content,
  required Widget Function(WatchParams params) page,
  Object? Function(MobilePageState state)? errorFor,
  void Function(ProviderContainer container)? seed,
  bool Function(MobilePageState state)? landscape,
}) => [
  for (final state in MobilePageState.values)
    WidgetbookUseCase(
      name: '${state.label} · $subject',
      builder: (context) {
        final p = params();
        final container = mobilePageContainer(
          page: state,
          params: p,
          content: content(),
          error: errorFor?.call(state),
        );
        return MobilePageStage(
          container: container,
          landscape: landscape?.call(state) ?? false,
          script: state == MobilePageState.content ? seed : null,
          builder: (_) => page(p),
        );
      },
    ),
];
