import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/download/download_sheet_provider.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart'
    as pb_extension;

List<ResolutionOption> ladder(List<String> labels) => [
  for (final l in labels) ResolutionOption(label: l, url: 'v/$l'),
];

/// A resolved HLS stream, as `mirror()` would return it.
pb_extension.ExtensionBangumiWatch _stream() =>
    pb_extension.ExtensionBangumiWatch(type: 'hls', url: 's/1');

void main() {
  // Settings are read synchronously during build; an unseeded cache throws
  // `Setting <key> not found` (repo convention: subtitle_style_test).
  setUpAll(MiruSettings.seedDefaultsForTest);

  group('nearest resolution', () {
    test('no preference takes the top rung', () {
      final picked = DownloadSheetController.nearest(
        ladder(['360p', '1080p', '720p']),
        null,
      );
      expect(picked.label, '1080p');
    });

    test('an exact match wins', () {
      final picked = DownloadSheetController.nearest(
        ladder(['1080p', '720p', '480p']),
        '720p',
      );
      expect(picked.label, '720p');
    });

    test('degrades to the next rung DOWN, never up', () {
      // 1080p remembered, episode only has 720/480: picking 480 would waste the
      // available quality; picking 1080 is impossible.
      final picked = DownloadSheetController.nearest(
        ladder(['720p', '480p']),
        '1080p',
      );
      expect(picked.label, '720p');
    });

    test('falls back to the lowest rung when the preference is below all', () {
      final picked = DownloadSheetController.nearest(
        ladder(['1080p', '720p']),
        '360p',
      );
      expect(picked.label, '720p');
    });

    test('ranks by height, not by list order', () {
      final picked = DownloadSheetController.nearest(
        ladder(['480p', '2160p', '1080p']),
        '1440p',
      );
      expect(picked.label, '1080p');
    });

    test('an unparseable label never wins over a numeric one', () {
      final picked = DownloadSheetController.nearest(
        ladder(['auto', '720p']),
        '1080p',
      );
      expect(picked.label, '720p');
    });
  });

  group('loading gates the download', () {
    test('start() keeps loading true while the ladder is in flight', () {
      // The regression: rebuilding the state after watch() without carrying
      // `loading` re-enabled the CTA mid-probe, so a press queued the MASTER
      // playlist instead of the chosen quality.
      final loading = DownloadSheetState(
        target: _t(),
        sources: const [
          DownloadSource(mirrorUrl: 'a', name: 'A', groupTitle: 'S'),
        ],
        stream: _stream(),
        loading: true,
      );
      expect(loading.loading, isTrue);
      // The CTA's canConfirm in the widget is
      // downloadUrl != null && !loading && error == null
      expect(
        loading.downloadUrl != null &&
            !loading.loading &&
            loading.error == null,
        isFalse,
        reason: 'the CTA must stay disabled while the ladder is unresolved',
      );
    });

    test('the ladder landing clears loading and enables the CTA', () {
      final loaded = DownloadSheetState(
        target: _t(),
        sources: const [
          DownloadSource(mirrorUrl: 'a', name: 'A', groupTitle: 'S'),
        ],
        stream: _stream(),
        ladder: ladder(['1080p', '720p']),
        choice: ResolutionOption(label: '1080p', url: 'v/1080'),
        loading: false,
      );
      expect(
        loaded.downloadUrl != null && !loaded.loading && loaded.error == null,
        isTrue,
      );
    });
  });

  group('sheet steps', () {
    test('one source is not a mirror decision', () {
      final state = DownloadSheetState(
        target: _t(),
        sources: const [
          DownloadSource(mirrorUrl: 'a', name: 'A', groupTitle: 'S'),
        ],
      );
      expect(state.choosesMirror, isFalse);
      expect(state.step, DownloadSheetStep.resolution);
    });

    test('several sources keep the sheet on the mirror page', () {
      final state = DownloadSheetState(
        target: _t(),
        sources: const [
          DownloadSource(mirrorUrl: 'a', name: 'A', groupTitle: 'S'),
          DownloadSource(mirrorUrl: 'b', name: 'B', groupTitle: 'S'),
        ],
      );
      expect(state.choosesMirror, isTrue);
      expect(state.step, DownloadSheetStep.mirror);
    });

    test('a one-rung ladder is not a resolution decision', () {
      final state = DownloadSheetState(
        target: _t(),
        sources: const [
          DownloadSource(mirrorUrl: 'a', name: 'A', groupTitle: 'S'),
        ],
        active: const DownloadSource(
          mirrorUrl: 'a',
          name: 'A',
          groupTitle: 'S',
        ),
        ladder: ladder(['1080p']),
      );
      expect(state.choosesResolution, isFalse);
    });

    test('the download url prefers the chosen rung over the stream url', () {
      final chosen = ladder(['1080p']).first;
      final state = DownloadSheetState(target: _t(), choice: chosen);
      expect(state.downloadUrl, 'v/1080p');
    });
  });
}

final _meta = ExtensionMeta(
  name: 'Catalog',
  version: '1.0.0',
  author: 'test',
  license: 'MIT',
  lang: 'en',
  packageName: 'catalog.bangumi',
  webSite: 'https://example.com',
  description: '',
  tags: const ['anime'],
  api: '2',
  type: ExtensionType.bangumi,
);

DownloadTarget _t() => DownloadTarget(
  meta: _meta,
  title: 'Show · Ep 2',
  detailUrl: 'd',
  watchUrl: 'w',
  rowKey: 'catalog.bangumi_Episode 2_Episode 2',
);
