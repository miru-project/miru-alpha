import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:archive/archive.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/utils/download/local_page_loader.dart';
import 'package:path/path.dart' as p;

/// The offline manga page path: the singleton loader streams pages out of a
/// downloaded .cbz, and the provider hands them to the framework's image
/// cache — which owns the decoded frame (the loader must never dispose an
/// image a widget is painting).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tmp;
  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('local_page_loader_test');
    LocalPageLoader.instance.dispose();
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
  });
  tearDown(() async {
    LocalPageLoader.instance.dispose();
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  Future<List<int>> pngBytes() async {
    final image = await createTestImage(width: 1, height: 1);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }

  Future<String> writeCbz(int pages) async {
    final png = await pngBytes();
    final archive = Archive();
    for (var i = 0; i < pages; i++) {
      archive.addFile(ArchiveFile('00$i.png', png.length, png));
    }
    final cbz = File(p.join(tmp.path, 'Chapter.cbz'));
    cbz.writeAsBytesSync(ZipEncoder().encode(archive));
    return cbz.path;
  }

  test(
    'pageCount reads the central directory without inflating entries',
    () async {
      final cbz = await writeCbz(4);
      expect(LocalPageLoader.instance.pageCount(cbz), 4);
    },
  );

  test('the provider resolves a page through the image cache', () async {
    final cbz = await writeCbz(2);
    final provider = LocalPageLoader.instance.pageProvider(cbz, 0);

    final stream = provider.resolve(const ImageConfiguration());
    final completer = Completer<ImageInfo>();
    late ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        if (!completer.isCompleted) completer.complete(info);
      },
      onError: (Object e, StackTrace? s) {
        if (!completer.isCompleted) completer.completeError(e, s);
      },
    );
    stream.addListener(listener);
    final info = await completer.future;
    stream.removeListener(listener);

    expect(info.image.width, 1, reason: 'the PNG decoded');
    info.image.dispose();
  });

  test('pageBytes is null out of range and for unreadable artifacts', () async {
    final cbz = await writeCbz(1);
    expect(await LocalPageLoader.instance.pageBytes(cbz, 5), isNull);
    expect(await LocalPageLoader.instance.pageBytes(cbz, -1), isNull);
    expect(
      await LocalPageLoader.instance.pageBytes(p.join(tmp.path, 'x.mp4'), 0),
      isNull,
    );
  });

  test('dispose closes archives; the loader still works after', () async {
    final cbz = await writeCbz(1);
    expect(LocalPageLoader.instance.pageCount(cbz), 1);

    LocalPageLoader.instance.dispose();
    expect(
      LocalPageLoader.instance.pageCount(cbz),
      1,
      reason: 'the loader must re-open on demand',
    );
  });
}
