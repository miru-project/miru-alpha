import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:grpc/grpc.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/grpc_client.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension.pb.dart'
    as pb;
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart'
    as pb_extension;
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/provider/download/download_sheet_provider.dart';
import 'package:miru_alpha/provider/download/episode_batch_provider.dart';
import 'package:miru_alpha/provider/download/episode_download_provider.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/ui/features/detail/detail_loading_page.dart';
import 'package:miru_alpha/ui/features/detail/widget/download_button.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_download_button.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

import '../../provider/download_fakes.dart';

/// Desktop detail feedback: a refresh shows it is running, the download
/// dialog shows live state and picks quality in a dialog.
const _url = 'https://example.com/show';
const DetailRef _ref = (package: 'pkg', detailUrl: _url);

final _meta = ExtensionMeta(
  name: 'Src',
  version: '1',
  author: 't',
  license: 'MIT',
  lang: 'en',
  packageName: 'pkg',
  webSite: '',
  tags: const [],
  api: '2',
  type: ExtensionType.bangumi,
);

final _detail = Detail(
  title: 'Shangri-La Frontier',
  package: 'pkg',
  detailUrl: _url,
  downloaded: const [],
  episodes: [
    ExtensionEpisodeGroup(
      title: 'S1',
      urls: [
        for (var i = 1; i <= 12; i++)
          ExtensionEpisode(name: 'Episode $i', url: 'ep$i'),
      ],
    ),
    ExtensionEpisodeGroup(
      title: 'S2',
      urls: [ExtensionEpisode(name: 'Second 1', url: 's2')],
    ),
  ],
);

String _key(int i) => episodeTaskKey('pkg', 'S1', 'Episode $i');

class _GatedExtension extends FakeExtensionService {
  static Completer<pb.DetailResponse> gate = Completer();

  @override
  Future<pb.DetailResponse> detail(ServiceCall c, pb.DetailRequest r) =>
      gate.future;
}

class _RefreshingDetial extends Detial {
  static Completer<bool> gate = Completer();
  static int calls = 0;

  @override
  DetialState build(String detailUrl, {required ExtensionMeta meta}) =>
      DetialState(selectedGroup: ValueNotifier(0), status: DetialStatus.error);

  @override
  Future<bool> refreshFromExtension() async {
    calls++;
    state = state.copyWith(refreshing: true);
    final ok = await gate.future;
    state = state.copyWith(refreshing: false);
    return ok;
  }
}

class _FakeBatch extends EpisodeBatchNotifier {
  _FakeBatch() : super(_ref);
  static List<String> queued = [];
  static String quality = '';
  static _FakeBatch? live;

  @override
  EpisodeBatch build() {
    live = this;
    return super.build();
  }

  @override
  Future<bool> add(List<DownloadTarget> targets, {String quality = ''}) async {
    queued = [for (final t in targets) t.watchUrl];
    _FakeBatch.quality = quality;
    state = EpisodeBatch(running: true, total: targets.length);
    return true;
  }

  void finish(Set<String> failed) =>
      state = state.copyWith(running: false, failed: failed);
}

class _FakeSheet extends DownloadSheetController {
  static int queued = 0;

  @override
  DownloadSheetState build(DownloadTarget target) {
    const source = DownloadSource(
      mirrorUrl: 'm',
      name: 'Filemoon',
      groupTitle: 'Server',
    );
    const ladder = [
      ResolutionOption(label: '1080p', url: 'a', bytes: 412000000),
      ResolutionOption(label: '720p', url: 'b', bytes: 235000000),
    ];
    return DownloadSheetState(
      target: target,
      sources: const [source],
      active: source,
      stream: pb_extension.ExtensionBangumiWatch(type: 'hls', url: 's'),
      ladder: ladder,
      choice: ladder.first,
      probeEstimated: true,
    );
  }

  @override
  Future<void> start() async {}

  @override
  Future<int> download() async => ++queued;
}

const _desktop = TargetPlatformVariant({TargetPlatform.linux});

final _boundary = GlobalKey();

/// Set SHOT_DIR to write a PNG for a visual pass.
Future<void> _shot(WidgetTester tester, String name) async {
  final dir = Platform.environment['SHOT_DIR'];
  if (dir == null) return;
  final boundary =
      _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$dir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  setUpAll(() async {
    await I18nStatic.warmUp();
    if (Platform.environment['SHOT_DIR'] != null) {
      final manifest = await rootBundle.loadStructuredData(
        'FontManifest.json',
        (s) async =>
            RegExp(r'"family":"([^"]+)","fonts":\[(.*?)\]\}')
                .allMatches(s)
                .map((m) => (m[1]!, m[2]!))
                .toList(),
      );
      for (final (family, fonts) in manifest) {
        final loader = FontLoader(family);
        for (final a in RegExp(r'"asset":"([^"]+)"').allMatches(fonts)) {
          loader.addFont(rootBundle.load(Uri.decodeFull(a[1]!)));
        }
        await loader.load();
      }
    }
  });
  setUp(MiruSettings.seedDefaultsForTest);

  Future<void> pump(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(body: home),
        ),
        GoRoute(
          path: '/home/download/queue',
          builder: (_, _) => const Text('QUEUE PAGE'),
        ),
      ],
    );
    addTearDown(router.dispose);
    proto.DownloadProgress task(int i, proto.DownloadStatus s, int p) =>
        proto.DownloadProgress(
          taskId: i,
          key: _key(i),
          package: 'pkg',
          detailUrl: _url,
          status: s,
          progress: p,
          total: 100,
        );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          fetchDetailProvider('pkg', _url).overrideWith((_) async => _detail),
          detialProvider(_url, meta: _meta).overrideWith(_RefreshingDetial.new),
          downloadProvider.overrideWith(
            () => _FakeDownloads(
              DownloadState(
                active: [
                  task(2, proto.DownloadStatus.DOWNLOADING, 42),
                  task(3, proto.DownloadStatus.FAILED, 10),
                ],
              ),
            ),
          ),
          episodeBatchProvider(_ref).overrideWith(_FakeBatch.new),
          detailDownloadsProvider((package: 'pkg', detailUrl: _url))
              .overrideWith((_) async => [proto.Download(id: 1, key: _key(1))]),
          downloadSheetControllerProvider(
            DownloadTarget(
              meta: _meta,
              title: '',
              detailUrl: _url,
              watchUrl: 'ep4',
              rowKey: _key(4),
            ),
          ).overrideWith(_FakeSheet.new),
        ],
        child: RepaintBoundary(
          key: _boundary,
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            routerConfig: router,
            builder: (_, child) => FTheme(
              data: ThemeUtils.resolveTheme('zinc', 'none').desktop,
              child: child!,
            ),
          ),
        ),
      ),
    );
    await _settle(tester);
  }

  testWidgets('refresh shows the busy line until it lands', (tester) async {
    _RefreshingDetial.gate = Completer();
    _RefreshingDetial.calls = 0;
    await pump(tester, DetailLoadingPage(meta: _meta, detailUrl: _url));
    expect(find.byType(FProgress), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.f5);
    await _settle(tester);
    expect(find.byType(FProgress), findsOneWidget);
    expect(find.byIcon(FLucideIcons.refreshCw), findsNothing);
    await _shot(tester, 'refreshing');

    // second press while running: ignored
    await tester.sendKeyEvent(LogicalKeyboardKey.f5);
    expect(_RefreshingDetial.calls, 1);

    _RefreshingDetial.gate.complete(true);
    await _settle(tester);
    expect(find.byType(FProgress), findsNothing);
    expect(find.byIcon(FLucideIcons.refreshCw), findsOneWidget);
  }, variant: _desktop);

  testWidgets('download dialog: live state per row, quality in a dialog', (
    tester,
  ) async {
    await pump(
      tester,
      Center(
        child: DownloadButton(
          isIcon: false,
          detail: _detail,
          meta: _meta,
          detailUrl: _url,
        ),
      ),
    );
    await tester.tap(find.byType(DownloadButton));
    await _settle(tester);
    await _shot(tester, 'list');
    expect(find.text('Downloaded'), findsOneWidget);
    expect(find.text('Downloading 42%'), findsOneWidget);
    expect(find.text('Download failed'), findsOneWidget);

    // busy row: not selectable
    await tester.tap(find.text('Episode 2'), warnIfMissed: false);
    await _settle(tester);
    expect(find.text('1 selected'), findsNothing);

    _FakeSheet.queued = 0;
    await tester.tap(find.byType(EpisodeDownloadButton).at(3));
    await _settle(tester);
    await _shot(tester, 'quality');
    expect(find.byType(FDialog), findsNWidgets(2));
    expect(find.text('Filemoon'), findsOneWidget);
    expect(find.text('~412 MB'), findsOneWidget);
    await tester.tap(find.text('Download · ~412 MB'));
    await _settle(tester);
    expect(_FakeSheet.queued, 1);
    expect(find.byType(FDialog), findsOneWidget, reason: 'list stays open');
    expect(tester.takeException(), isNull);
  }, variant: _desktop);

  testWidgets('batch: select, range, group switch, queue, retry failed', (
    tester,
  ) async {
    await pump(
      tester,
      Center(
        child: DownloadButton(
          isIcon: false,
          detail: _detail,
          meta: _meta,
          detailUrl: _url,
        ),
      ),
    );
    await tester.tap(find.byType(DownloadButton));
    await _settle(tester);
    Future<void> press(String text) async {
      await tester.tap(find.text(text));
      await _settle(tester);
    }

    await press('Episode 5');
    expect(find.text('1 selected'), findsOneWidget);
    await press('Episode 5');
    expect(find.text('1 selected'), findsNothing);

    // Shift: range, either direction, over busy rows
    await press('Episode 5');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await press('Episode 1');
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    expect(find.text('2 selected'), findsNothing, reason: 'row 1 is saved');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await press('Episode 4');
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    expect(find.text('2 selected'), findsOneWidget);
    await _shot(tester, 'batch_selected');

    await press('Clear');
    expect(find.text('2 selected'), findsNothing);

    // 12 minus saved, downloading, failed
    await press('Select all');
    expect(find.text('9 selected'), findsOneWidget);

    await press('S2');
    expect(find.text('9 selected'), findsOneWidget);
    await press('Second 1');

    await tester.tap(find.text('Best quality'));
    await _settle(tester);
    await press('Up to 720p');
    await press('Download 10');
    expect(_FakeBatch.queued, [for (var i = 4; i <= 12; i++) 'ep$i', 's2']);
    expect(_FakeBatch.quality, '720p');
    expect(find.text('Adding 1 of 10…'), findsOneWidget);
    await _shot(tester, 'batch_running');

    _FakeBatch.live!.finish({_key(6)});
    await _settle(tester);
    expect(find.text('Adding 1 of 10…'), findsNothing);
    expect(find.text('1 selected'), findsOneWidget);
    expect(find.text('Download 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  }, variant: _desktop);

  testWidgets('batch: newest-first lists queue oldest first, short window', (
    tester,
  ) async {
    await pump(
      tester,
      Center(
        child: DownloadButton(
          isIcon: false,
          detail: Detail(
            title: 'T',
            package: 'pkg',
            detailUrl: _url,
            downloaded: const [],
            episodes: [
              ExtensionEpisodeGroup(
                title: 'G',
                urls: [
                  for (var i = 9; i >= 7; i--)
                    ExtensionEpisode(name: 'Chapter $i', url: 'c$i'),
                ],
              ),
            ],
          ),
          meta: _meta,
          detailUrl: _url,
        ),
      ),
    );
    tester.view.physicalSize = const Size(640, 480);
    await tester.tap(find.byType(DownloadButton));
    await _settle(tester);
    await tester.tap(find.text('Select all'));
    await _settle(tester);
    await tester.tap(find.text('Download 3'));
    await _settle(tester);
    expect(_FakeBatch.queued, ['c7', 'c8', 'c9']);
    await _shot(tester, 'batch_short');
    expect(tester.takeException(), isNull);
  }, variant: _desktop);

  testWidgets('show in downloads closes the dialog first', (tester) async {
    await pump(
      tester,
      Center(
        child: DownloadButton(
          isIcon: false,
          detail: _detail,
          meta: _meta,
          detailUrl: _url,
        ),
      ),
    );
    await tester.tap(find.byType(DownloadButton));
    await _settle(tester);
    await tester.tap(find.byType(EpisodeDownloadButton).at(1));
    await _settle(tester);
    await tester.tap(find.text('Show in downloads'));
    await _settle(tester);
    expect(find.text('QUEUE PAGE'), findsOneWidget);
    expect(find.byType(FDialog), findsNothing);
  }, variant: _desktop);

  test('the notifier flags a refresh and clears it when it fails', () async {
    final server = Server.create(
      services: [_GatedExtension(), FakeDownloadService()],
    );
    await server.serve(port: 0);
    MiruGrpcClient.testHost = '127.0.0.1';
    MiruGrpcClient.testPort = server.port!;
    MiruGrpcClient.resetForTest();
    addTearDown(server.shutdown);
    addTearDown(MiruGrpcClient.channel.shutdown);

    final container = ProviderContainer(
      overrides: [
        downloadProvider.overrideWith(() => _FakeDownloads(DownloadState())),
      ],
    );
    addTearDown(container.dispose);
    final pr = detialProvider(_url, meta: _meta);
    container.listen(pr, (_, _) {});
    // no Db service: the first load fails
    for (var i = 0; i < 100; i++) {
      if (container.read(pr).status == DetialStatus.error) break;
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    final done = container.read(pr.notifier).refreshFromExtension();
    expect(container.read(pr).refreshing, isTrue);
    expect(
      await container.read(pr.notifier).refreshFromExtension(),
      isFalse,
      reason: 'one at a time',
    );
    _GatedExtension.gate.future.ignore();
    _GatedExtension.gate.completeError(const GrpcError.unavailable('down'));
    expect(await done, isFalse);
    expect(container.read(pr).refreshing, isFalse);
  });
}

class _FakeDownloads extends DownloadNotifier {
  _FakeDownloads(this.initial);
  final DownloadState initial;

  @override
  AsyncValue<DownloadState> build() => AsyncData(initial);

  @override
  Future<List<proto.Download>> getDownloadsByPackageAndDetailUrl(
    String package,
    String detailUrl,
  ) async => const [];
}
