import 'dart:async';
import 'dart:io';

import 'package:fixnum/fixnum.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/miru_core/grpc_client.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension.pb.dart'
    as pb;
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart'
    as pbm;
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/download/download_sheet_provider.dart';
import 'package:miru_alpha/provider/download/episode_batch_provider.dart';
import 'package:miru_alpha/provider/download/episode_download_provider.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/utils/core/miru_directory.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import 'download_fakes.dart';

/// Batch queueing over the real wire path (watch → mirror → probe →
/// download), with nothing listening: the dialog may be closed.
const DetailRef _ref = (package: 'pkg', detailUrl: 'show');

/// 'bad' fails; a gated url waits for its completer.
class _Extension extends FakeExtensionService {
  static final Map<String, Completer<void>> gates = {};

  @override
  Future<pb.WatchResponse> watch(ServiceCall c, pb.WatchRequest r) async {
    await gates[r.url]?.future;
    if (r.url == 'bad') throw const GrpcError.unavailable('down');
    return pb.WatchResponse(
      watch: pbm.ExtensionWatch(
        defaultGroup: 'Sub',
        groups: [
          pbm.ExtensionMirrorGroup(
            title: 'Dub',
            mirrors: [pbm.ExtensionMirror(name: 'D', url: 'dub')],
          ),
          pbm.ExtensionMirrorGroup(
            title: 'Sub',
            mirrors: [pbm.ExtensionMirror(name: 'S', url: 'sub')],
          ),
        ],
      ),
    );
  }

  @override
  Future<pb.MirrorResponse> mirror(ServiceCall c, pb.MirrorRequest r) async {
    FakeExtensionService.mirrorCalls.add(r.url);
    return pb.MirrorResponse(
      bangumi: pbm.ExtensionBangumiWatch(type: 'hls', url: 'master'),
    );
  }
}

class _Downloads extends FakeDownloadService {
  @override
  Future<proto.ProbeMediaResponse> probeMedia(
    ServiceCall c,
    proto.ProbeMediaRequest r,
  ) async => proto.ProbeMediaResponse(
    variants: [
      for (final h in ['1920x1080', '1280x720', '640x360'])
        proto.AvailableHlsVariant(
          resolution: h,
          url: h,
          estimatedBytes: Int64(1),
        ),
    ],
  );
}

class _State extends DownloadNotifier {
  @override
  AsyncValue<DownloadState> build() => AsyncData(DownloadState());
}

DownloadTarget _target(String url) => DownloadTarget(
  meta: ExtensionMeta(
    name: 'n',
    version: '1',
    author: '',
    license: '',
    lang: '',
    packageName: 'pkg',
    webSite: '',
    tags: const [],
    api: '2',
    type: ExtensionType.bangumi,
  ),
  title: url,
  detailUrl: 'show',
  watchUrl: url,
  rowKey: 'k-$url',
);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/connectivity'),
          (call) async => call.method == 'check' ? ['wifi'] : null,
        );
    MiruSettings.seedDefaultsForTest();
    final tmp = await Directory.systemTemp.createTemp('miru_batch_test');
    addTearDown(() => tmp.delete(recursive: true));
    PathProviderPlatform.instance = FakePathProvider({
      for (final k in ['temp', 'docs', 'support', 'downloads']) k: tmp.path,
    });
    await MiruDirectory.ensureInitialized();
    final server = Server.create(services: [_Extension(), _Downloads()]);
    await server.serve(port: 0);
    MiruGrpcClient.testHost = '127.0.0.1';
    MiruGrpcClient.testPort = server.port!;
    MiruGrpcClient.resetForTest();
    addTearDown(server.shutdown);
  });

  late ProviderContainer container;
  setUp(() {
    FakeExtensionService.reset();
    FakeDownloadService.reset();
    FakeDownloadService.autoPromote = false;
    _Extension.gates.clear();
    container = ProviderContainer(
      overrides: [downloadProvider.overrideWith(_State.new)],
    );
    container.listen(downloadProvider, (_, _) {});
  });
  tearDown(() => container.dispose());

  Set<String> preparing() =>
      container.read(downloadProvider).value!.preparingKeys;

  Future<void> until(bool Function() ok) async {
    for (var i = 0; i < 200 && !ok(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(ok(), isTrue);
  }

  List<String> queued() => [
    for (final r in FakeDownloadService.downloadRequests) r.watchUrl,
  ];

  test(
    'queues in order: default mirror, nearest rung, skips a failure',
    () async {
      final n = container.read(episodeBatchProvider(_ref).notifier);
      expect(
        await n.add([
          for (final u in ['a', 'bad', 'b']) _target(u),
        ], quality: '480p'),
        isTrue,
      );
      await until(() => queued().length == 2 && preparing().isEmpty);
      expect(queued(), ['a', 'b']);
      expect(FakeExtensionService.mirrorCalls, ['sub', 'sub']);
      final r = FakeDownloadService.downloadRequests.first;
      expect(r.url, '640x360');
      expect(r.key, 'k-a');
      expect(r.mediaType, proto.DownloadMediaType.hls);
    },
  );

  test('no preference takes the top rung', () async {
    final n = container.read(episodeBatchProvider(_ref).notifier);
    await n.add([_target('a')]);
    await until(() => queued().isNotEmpty);
    expect(FakeDownloadService.downloadRequests.single.url, '1920x1080');
    // Or it is still running when the container goes.
    await until(() => !container.read(episodeBatchProvider(_ref)).running);
  });

  test('reports progress, joins a second add, stops the rest', () async {
    _Extension.gates['a'] = Completer();
    final pr = episodeBatchProvider(_ref);
    container.listen(pr, (_, _) {});
    final n = container.read(pr.notifier);
    await n.add([_target('a'), _target('b')]);
    await n.add([_target('c')]);
    expect(container.read(pr).total, 3);
    expect(container.read(pr).current, 1);
    expect(preparing(), {'k-a', 'k-b', 'k-c'});

    n.stop();
    expect(preparing(), {'k-a'});
    _Extension.gates['a']!.complete();
    await until(() => !container.read(pr).running);
    expect(queued(), ['a']);
    expect(container.read(pr).added, 1);
    expect(container.read(pr).failed, isEmpty);
    expect(preparing(), isEmpty);
  });

  test('a failure is named so the dialog can reselect it', () async {
    final pr = episodeBatchProvider(_ref);
    container.listen(pr, (_, _) {});
    await container.read(pr.notifier).add([_target('bad')]);
    await until(() => !container.read(pr).running);
    expect(container.read(pr).failed, {'k-bad'});
  });
}
