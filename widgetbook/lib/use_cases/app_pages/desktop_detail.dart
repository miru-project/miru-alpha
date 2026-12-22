/// The real desktop detail page (`DetailLoadingPage` at desktop width) over
/// seeded providers: loaded (history, cast, two groups) and notifier error.
library;

import 'dart:convert';

import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/network.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/model/tmdb_model.dart';
import 'package:miru_alpha/provider/application_controller_provider.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/provider/download/episode_download_provider.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/ui/features/detail/detail_loading_page.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/miru_themes.dart';
import 'package:widgetbook/widgetbook.dart';

import 'app_pages.dart' show FakeApplicationController;

const _pkg = 'test.pkg';
const _url = 'https://example.com/frieren';

WidgetbookComponent desktopDetailComponent() {
  return WidgetbookComponent(
    name: 'Detail page · desktop (app)',
    useCases: [
      WidgetbookUseCase(
        name: 'Loaded',
        builder: (context) => _story(context, failed: false),
      ),
      WidgetbookUseCase(
        name: 'Loaded — narrow body (sticky tracking)',
        builder: (context) => _story(context, failed: false, bodyWidth: 900),
      ),
      WidgetbookUseCase(
        name: 'Episode downloads — grid',
        builder: (context) => _story(context, failed: false, downloads: 'grid'),
      ),
      WidgetbookUseCase(
        name: 'Episode downloads — list',
        builder: (context) => _story(context, failed: false, downloads: 'list'),
      ),
      WidgetbookUseCase(
        name: 'Failed to fetch — retry tile',
        builder: (context) => _story(context, failed: true),
      ),
    ],
  );
}

ExtensionMeta _meta() => ExtensionMeta(
  name: 'ExampleA',
  version: '2.0.0',
  author: 't',
  license: 'MIT',
  lang: 'en',
  packageName: _pkg,
  webSite: 'https://example.com',
  description: 'test provider',
  tags: const [],
  api: 'v2',
  type: ExtensionType.bangumi,
);

String _ep(int g, int i) => '$_url/s$g/ep$i';

proto.Detail _protoDetail() {
  final fixture = proto.Detail()
    ..title = "Frieren: Beyond Journey's End"
    ..cover = 'https://picsum.photos/seed/frieren/440/660'
    ..desc =
        'After the party of heroes defeated the Demon King, they restored '
        'peace to the land and returned to lives of solitude. Generations '
        'pass, and the elven mage Frieren comes face to face with humanity’s '
        'mortality. She takes on a new apprentice and promises to fulfil old '
        'friends’ dying wishes, setting off on a journey to understand the '
        'humans she once travelled with. Along the way she meets old allies, '
        'new rivals and the lingering traces of a war long over.'
    ..detailUrl = _url
    ..package = _pkg
    ..episodes = jsonEncode([
      {
        'title': 'Season 1',
        'urls': [
          for (var i = 1; i <= 28; i++)
            {'name': 'Episode $i', 'url': _ep(1, i)},
        ],
      },
      {
        'title': 'Season 2',
        'urls': [
          for (var i = 1; i <= 12; i++)
            {'name': 'Episode $i', 'url': _ep(2, i)},
        ],
      },
    ]);
  fixture.tags.addAll(['Adventure', 'Drama', 'Fantasy', 'Shounen']);
  return fixture;
}

List<ExtensionListItem> _results() => [
  for (final (t, u) in const [
    ('Dungeon Meshi', '$_url-a'),
    ("Frieren: Beyond Journey's End", _url),
    ('Solo Leveling', '$_url-b'),
  ])
    ExtensionListItem()
      ..title = t
      ..url = u,
];

History _h(int i, int progress) => History(
  package: _pkg,
  url: _ep(1, i),
  detailUrl: _url,
  type: 'bangumi',
  episodeGroupId: 0,
  episodeId: i - 1,
  title: 'Frieren',
  episodeTitle: 'Episode $i',
  progress: progress,
  totalProgress: 1440,
  date: DateTime(2026, 12, 1),
);

class _LoadedDetial extends Detial {
  @override
  DetialState build(String detailUrl, {required ExtensionMeta meta}) {
    return DetialState(
      selectedGroup: ValueNotifier<int>(0),
      status: DetialStatus.ready,
      detailInfo: _protoDetail(),
      historyList: [_h(1, 1440), _h(2, 1440), _h(3, 1440), _h(4, 610)],
      tmdbDetail: TMDBDetail(
        id: 1,
        mediaType: 'tv',
        title: 'Frieren',
        cover: '',
        genres: const ['Animation'],
        languages: const ['ja'],
        images: const [],
        status: 'Returning',
        releaseDate: '2023-09-29',
        runtime: 24,
        originalTitle: '葬送のフリーレン',
        casts: [
          for (final (n, c) in const [
            ('Atsumi Tanezaki', 'Frieren'),
            ('Kana Ichinose', 'Fern'),
            ('Chiaki Kobayashi', 'Stark'),
            ('Nobuhiko Okamoto', 'Himmel'),
            ('Yoji Ueda', 'Heiter'),
            ('Hiroki Touchi', 'Eisen'),
            ('Mutsumi Tamura', 'Sein'),
            ('Yoshino Aoyama', 'Übel'),
          ])
            TMDBCast(name: n, character: c),
        ],
      ),
    );
  }

  @override
  Future<void> retry() async {}

  @override
  Future<bool> refreshFromExtension() async => true;

  @override
  Future<void> fetchTMDBDetail(String title, String mediaType) async {}
}

class _FailedDetial extends Detial {
  @override
  DetialState build(String detailUrl, {required ExtensionMeta meta}) {
    return DetialState(
      selectedGroup: ValueNotifier<int>(0),
      status: DetialStatus.error,
      lastError: 'gRPC error 14, UNAVAILABLE: connection refused',
      lastErrorStack: StackTrace.current,
    );
  }

  @override
  Future<void> retry() async {}

  @override
  Future<bool> refreshFromExtension() async => false;
}

Widget _story(
  BuildContext context, {
  required bool failed,
  double? bodyWidth,
  String? downloads,
}) {
  MiruSettings.seedDefaults();
  if (downloads != null) {
    MiruSettings.setSettingSync(SettingKey.detailEpisodeLayout, downloads);
  }
  final meta = _meta();
  final platform = context.theme.colors.brightness == Brightness.dark
      ? MiruThemes.zinc.dark
      : MiruThemes.zinc.light;
  final container = ProviderContainer(
    overrides: [
      fetchDetailProvider(
        _pkg,
        _url,
      ).overrideWith((ref) => MiruCoreEndpoint.detailFromProto(_protoDetail())),
      detialProvider(
        _url,
        meta: meta,
      ).overrideWith(failed ? _FailedDetial.new : _LoadedDetial.new),
      // every episode pinned: no download backend in the catalog
      for (final (g, n) in const [('Season 1', 28), ('Season 2', 12)])
        for (var i = 1; i <= n; i++)
          episodeDownloadProvider((
            package: _pkg,
            detailUrl: _url,
            key: episodeTaskKey(_pkg, g, 'Episode $i'),
          )).overrideWithValue(
            downloads != null && g == 'Season 1'
                ? sampleEpisodeDownload(i)
                : EpisodeDownload.none,
          ),
      applicationControllerProvider.overrideWith(
        () => FakeApplicationController(
          ApplicationState(
            themeText: 'light',
            baseColor: 'zinc',
            primaryColor: 'zinc',
            themeData: platform.desktop,
            themeMode: ThemeMode.light,
            language: 'en',
          ),
        ),
      ),
    ],
  );
  return UncontrolledProviderScope(
    container: container,
    child: FTheme(
      data: platform.desktop,
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        routerConfig: GoRouter(
          initialLocation: '/search/single/detail',
          routes: [
            GoRoute(
              path: '/search',
              builder: (_, _) =>
                  const Scaffold(body: Center(child: Text('/search'))),
              routes: [
                GoRoute(
                  path: 'single',
                  builder: (_, _) => const Scaffold(
                    body: Center(child: Text('/search/single')),
                  ),
                  routes: [
                    GoRoute(
                      path: 'detail',
                      builder: (_, _) => Scaffold(
                        backgroundColor: platform.desktop.colors.background,
                        // narrow body: app sidebar eats width at desktop size
                        body: Align(
                          alignment: Alignment.centerRight,
                          child: SizedBox(
                            width: bodyWidth ?? double.infinity,
                            child: DetailLoadingPage(
                              meta: meta,
                              detailUrl: _url,
                              items: _results(),
                              index: 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            for (final path in const ['/mobileWebView', '/watch'])
              GoRoute(
                path: path,
                builder: (_, _) => Scaffold(body: Center(child: Text(path))),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Catalog fixture: ep 1–2 saved, 3 downloading, 4 paused, 5 queued,
/// 6 failed, 7 preparing, rest idle.
EpisodeDownload sampleEpisodeDownload(int i) {
  proto.DownloadProgress task(proto.DownloadStatus s, {String error = ''}) =>
      proto.DownloadProgress()
        ..taskId = 100 + i
        ..status = s
        ..progress = s == proto.DownloadStatus.PAUSED ? 67 : 42
        ..total = 100
        ..error = error;
  return switch (i) {
    1 || 2 => EpisodeDownload(
      EpisodeDownloadPhase.downloaded,
      saved: proto.Download()
        ..id = i
        ..savePath = '/tmp/ep$i.mp4'
        ..status = proto.DownloadStatus.COMPLETED,
    ),
    3 => episodeDownloadFromTask(task(proto.DownloadStatus.DOWNLOADING)),
    4 => episodeDownloadFromTask(task(proto.DownloadStatus.PAUSED)),
    5 => episodeDownloadFromTask(task(proto.DownloadStatus.QUEUED)),
    6 => episodeDownloadFromTask(
      task(
        proto.DownloadStatus.FAILED,
        error: 'HTTP 403 from the mirror — the link expired',
      ),
    ),
    7 => const EpisodeDownload(EpisodeDownloadPhase.preparing),
    _ => EpisodeDownload.none,
  };
}
