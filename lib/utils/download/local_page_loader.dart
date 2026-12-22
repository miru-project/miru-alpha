import 'dart:collection';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:miru_alpha/utils/download/local_chapter_archive.dart';

/// Page keys of a local chapter: `local:<path>:<index>`, one stable identity
/// per page; ImageWidget resolves each through [LocalPageImageProvider].
List<String> localPageKeys(String? path, int count) {
  if (path == null || path.isEmpty) return const [];
  return List<String>.generate(count, (i) => 'local:$path:$i');
}

/// The one loader for pages of downloaded chapters.
///
/// A cbz page is not a file — it is a byte range inside the archive — so it
/// cannot go through `Image.file`/`Image.network`. Pages are streamed out of
/// the archive on demand and exposed to the framework as an
/// [ImageProvider] ([pageProvider]), so [ExtendedImage] treats a downloaded
/// page exactly like a network one: same image cache, same load states, same
/// placeholder plumbing, and the FRAMEWORK owns the decoded image's lifetime
/// (the loader must never dispose an image the widget tree is painting).
///
/// The loader keeps only the open archives warm (LRU-capped). Decoded frames
/// are owned by Flutter's image cache, keyed on (path, index).
class LocalPageLoader {
  LocalPageLoader._();

  static final LocalPageLoader instance = LocalPageLoader._();

  /// How many artifacts stay open at once.
  static const int _archiveCap = 3;

  final LinkedHashMap<String, LocalChapterArchive> _archives =
      LinkedHashMap<String, LocalChapterArchive>();

  /// In-flight page loads, so a page already streaming is not inflated twice.
  final Map<String, Future<Uint8List?>> _pending = {};

  /// Page count of [savePath], or 0 when it is not a readable artifact.
  int pageCount(String? savePath) {
    if (savePath == null || savePath.isEmpty) return 0;
    return _archive(savePath)?.length ?? 0;
  }

  /// The image provider for page [index] of the chapter at [savePath].
  ///
  /// Feeds [ExtendedImage] like any other provider — placeholder, error
  /// child, caching and disposal all behave as they do for network pages.
  LocalPageImageProvider pageProvider(String savePath, int index) =>
      LocalPageImageProvider(savePath, index);

  /// Streams page [index]'s bytes out of the archive (partial read).
  Future<Uint8List?> pageBytes(String savePath, int index) {
    final key = '$savePath#$index';
    final inFlight = _pending[key];
    if (inFlight != null) return inFlight;

    final future = _archive(savePath)?.page(index) ?? Future.value(null);
    _pending[key] = future;
    return future.whenComplete(() => _pending.remove(key));
  }

  LocalChapterArchive? _archive(String savePath) {
    final existing = _archives.remove(savePath);
    if (existing != null) {
      _archives[savePath] = existing; // refresh LRU position
      return existing;
    }
    final opened = LocalChapterArchive.open(savePath);
    if (opened == null) return null;
    _archives[savePath] = opened;
    while (_archives.length > _archiveCap) {
      _archives.remove(_archives.keys.first)?.close();
    }
    return opened;
  }

  /// Releases every open archive. Decoded images belong to the framework's
  /// image cache and are NOT disposed here.
  void dispose() {
    for (final archive in _archives.values) {
      archive.close();
    }
    _archives.clear();
    _pending.clear();
  }
}

/// The image of one page inside a downloaded chapter.
///
/// A straight [ImageProvider] over the archive entry: [loadImage] streams the
/// bytes (partial read) and decodes them with the callback the framework
/// supplies, so the resulting handle is cached and disposed by the image
/// cache exactly like a network image — no manual lifecycle to get wrong.
class LocalPageImageProvider extends ImageProvider<LocalPageImageProvider> {
  const LocalPageImageProvider(this.savePath, this.index);

  final String savePath;
  final int index;

  @override
  Future<LocalPageImageProvider> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<LocalPageImageProvider>(this);

  @override
  ImageStreamCompleter loadImage(
    LocalPageImageProvider key,
    ImageDecoderCallback decode,
  ) {
    return OneFrameImageStreamCompleter(_load(key, decode));
  }

  Future<ImageInfo> _load(
    LocalPageImageProvider key,
    ImageDecoderCallback decode,
  ) async {
    final archive = LocalPageLoader.instance.pageBytes(key.savePath, key.index);
    final bytes = await archive;
    if (bytes == null || bytes.isEmpty) {
      throw StateError('page ${key.index} unavailable in ${key.savePath}');
    }
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final codec = await decode(buffer);
    final frame = await codec.getNextFrame();
    return ImageInfo(image: frame.image, scale: 1.0);
  }

  @override
  bool operator ==(Object other) =>
      other is LocalPageImageProvider &&
      other.savePath == savePath &&
      other.index == index;

  @override
  int get hashCode => Object.hash(savePath, index);

  @override
  String toString() => 'LocalPageImageProvider($savePath, $index)';
}
