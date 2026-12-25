import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/model/watch_result.dart';
import 'package:miru_alpha/provider/watch/chapter_watch_cache.dart';
import 'package:miru_alpha/provider/watch/manga_reader_provider.dart';
import 'package:miru_alpha/utils/download/local_page_loader.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:path/path.dart' as p;

/// Next chapter downloaded: the window reads its .cbz (local page keys)
/// instead of landing a failed slot.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final meta = ExtensionMeta(
    name: 'm',
    version: '1',
    author: 't',
    license: 'MIT',
    lang: 'en',
    packageName: 'test.manga',
    webSite: 'https://example.com',
    tags: [],
    api: 'v2',
    type: ExtensionType.manga,
  );
  final episodes = [
    for (var i = 1; i <= 2; i++)
      ExtensionEpisode(name: 'Chapter $i', url: 'chapter-$i'),
  ];

  late Directory tmp;
  late Future<WatchResult> Function({
    required String watchUrl,
    required String detailUrl,
    required ExtensionMeta meta,
    String? mirrorUrl,
  })
  previous;

  setUp(() async {
    MiruSettings.seedDefaultsForTest();
    MiruSettings.setSettingSync(SettingKey.mangaReadingMode, 'webToon');
    WatchChapterCache.clear();
    LocalPageLoader.instance.dispose();
    tmp = await Directory.systemTemp.createTemp('manga_local_neighbour');
    previous = WatchChapterCache.resolver;
  });
  tearDown(() async {
    WatchChapterCache.clear();
    WatchChapterCache.resolver = previous;
    LocalPageLoader.instance.dispose();
    await tmp.delete(recursive: true);
  });

  String writeCbz(int pages) {
    final archive = Archive();
    for (var i = 0; i < pages; i++) {
      archive.addFile(ArchiveFile('00$i.png', 1, [0]));
    }
    final cbz = File(p.join(tmp.path, 'Chapter 2.cbz'));
    cbz.writeAsBytesSync(ZipEncoder().encode(archive));
    return cbz.path;
  }

  Future<List<String>?> nextAfterOpen(WatchResult Function() next) async {
    WatchChapterCache.resolver = ({
      required watchUrl,
      required detailUrl,
      required meta,
      mirrorUrl,
    }) async => next();
    final c = ProviderContainer();
    addTearDown(c.dispose);
    c.listen(mangaReaderProvider, (_, _) {});
    final notifier = c.read(mangaReaderProvider.notifier);
    notifier.open(
      groupIndex: 0,
      episodeIndex: 0,
      totalPage: 2,
      episodes: episodes,
      urls: const ['a', 'b'],
      meta: meta,
      detailUrl: 'detail',
      chapterName: 'Chapter 1',
    );
    notifier.onWebtoonOverscroll(40);
    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    final segments = c.read(mangaReaderProvider).segments;
    expect(segments, hasLength(2));
    expect(segments.last.episodeIndex, 1);
    return segments.last.failed ? null : segments.last.items;
  }

  test('downloaded next chapter loads its cbz pages', () async {
    final cbz = writeCbz(3);
    final items = await nextAfterOpen(
      () => WatchResult(
        data: proto.Download(
          savePath: cbz,
          status: proto.DownloadStatus.COMPLETED,
        ),
      ),
    );
    expect(items, ['local:$cbz:0', 'local:$cbz:1', 'local:$cbz:2']);
  });

  test('unreadable artifact still lands the failed slot (retryable)', () async {
    final items = await nextAfterOpen(
      () => WatchResult(
        data: proto.Download(savePath: p.join(tmp.path, 'missing.cbz')),
      ),
    );
    expect(items, isNull);
  });
}
