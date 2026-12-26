import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/model/watch_result.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart'
    as pb_extension;
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/provider/watch/chapter_watch_cache.dart';
import 'package:miru_alpha/provider/watch/manga_reader_provider.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

/// The watch session's loads through the shared chapter cache: one resolve
/// per chapter, and a mirror change always resolves again.
void main() {
  final meta = ExtensionMeta(
    name: 'Synthetic manga',
    version: '1',
    author: 'test',
    license: 'MIT',
    lang: 'en',
    packageName: 'test.manga',
    webSite: 'https://example.com',
    tags: [],
    api: 'v2',
    type: ExtensionType.manga,
  );

  List<String> pagesOf(String chapter, int count) => [
    for (var i = 0; i < count; i++) '$chapter-p$i',
  ];

  WatchResult makeResult(String url) {
    final chapter = RegExp(r'chapter-(\d+)').firstMatch(url)?.group(0) ?? url;
    final watch = pb_extension.ExtensionMangaWatch()
      ..urls.addAll(pagesOf(chapter, 2));
    return WatchResult(data: watch);
  }

  late int resolveCalls;
  late Future<WatchResult> Function({
    required String watchUrl,
    required String detailUrl,
    required ExtensionMeta meta,
    String? mirrorUrl,
  })
  previousResolver;

  setUp(() {
    MiruSettings.seedDefaultsForTest();
    MiruSettings.setSettingSync(SettingKey.mangaReadingMode, 'webToon');
    WatchChapterCache.clear();
    resolveCalls = 0;
    previousResolver = WatchChapterCache.resolver;
    WatchChapterCache.resolver =
        ({
          required watchUrl,
          required detailUrl,
          required meta,
          mirrorUrl,
        }) async {
          resolveCalls++;
          return makeResult(watchUrl);
        };
  });

  tearDown(() {
    WatchChapterCache.clear();
    WatchChapterCache.resolver = previousResolver;
  });

  ProviderContainer container() {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    return container;
  }

  test(
    'flipping to an unprefetched neighbour still resolves, one call',
    () async {
      final c = container();
      c.listen(mangaReaderProvider, (_, _) {});
      // Nothing was prefetched for chapter-3 — the load falls back to the
      // network path exactly once and lands as data.
      await c
          .read(watchSessionProvider.notifier)
          .load(watchUrl: 'chapter-3', detailUrl: 'detail', meta: meta);
      expect(resolveCalls, 1);
      expect(c.read(watchSessionProvider), isA<AsyncData<WatchResult>>());
    },
  );

  test('mirror change forces a re-resolve even for a cached chapter', () async {
    final c = container();
    c.listen(watchSessionProvider, (_, _) {});
    await c
        .read(watchSessionProvider.notifier)
        .load(watchUrl: 'chapter-3', detailUrl: 'detail', meta: meta);
    await c
        .read(watchSessionProvider.notifier)
        .load(
          watchUrl: 'chapter-3',
          detailUrl: 'detail',
          meta: meta,
          mirrorUrl: 'mirror-a',
        );
    expect(resolveCalls, 2);
  });
}
