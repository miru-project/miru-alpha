import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:path/path.dart' as p;

/// Random-access reader for a downloaded chapter artifact (`.cbz` manga /
/// `.txt` novel).
///
/// Manga pages live INSIDE the zip, so a page has no path of its own — it is
/// addressed by index. The archive is opened over a FILE-BACKED stream
/// ([InputFileStream]): only the central directory is held in memory, and
/// [page] seeks to one entry's offset and inflates exactly that entry, so a
/// 30-page chapter never loads more than the page being read.
class LocalChapterArchive {
  LocalChapterArchive._(this._inner);

  final _Inner _inner;

  /// Opens [savePath], or null when it is empty, missing or not an artifact
  /// this reader understands.
  static LocalChapterArchive? open(String? savePath) {
    if (savePath == null || savePath.isEmpty) return null;
    if (!File(savePath).existsSync()) return null;
    try {
      switch (p.extension(savePath).toLowerCase()) {
        case '.cbz':
          return LocalChapterArchive._(_CbzInner.open(savePath));
        case '.txt':
          return LocalChapterArchive._(_TxtInner(savePath));
        default:
          logger.warning('LocalChapterArchive: not an artifact: $savePath');
          return null;
      }
    } catch (e) {
      logger.warning('Failed to open local chapter $savePath: $e');
      return null;
    }
  }

  /// Page count: zip entries for a cbz, lines for a txt.
  int get length => _inner.length;

  /// Bytes of manga page [index], or null when out of range / unreadable.
  Future<Uint8List?> page(int index) => _inner.page(index);

  /// Novel text.
  Future<List<String>> lines() => _inner.lines();

  void close() => _inner.close();
}

sealed class _Inner {
  int get length;
  Future<Uint8List?> page(int index) async => null;
  Future<List<String>> lines() async => const [];
  void close() {}
}

/// One zip entry at a time, inflated from disk through a bounded buffer.
class _CbzInner extends _Inner {
  _CbzInner(this._archive, this._names, this._stream);

  final Archive _archive;
  final List<String> _names;
  final InputFileStream _stream;
  bool _closed = false;

  static _CbzInner open(String path) {
    final stream = InputFileStream(path);
    try {
      final archive = ZipDecoder().decodeStream(stream);
      final names = archive.files
          .where((f) => f.isFile)
          .map((f) => f.name)
          .toList();
      return _CbzInner(archive, names, stream);
    } catch (_) {
      stream.close();
      rethrow;
    }
  }

  @override
  int get length => _names.length;

  /// Partial retrieval: the stream seeks to this entry's local header and
  /// inflates only its bytes; nothing else in the archive is touched.
  @override
  Future<Uint8List?> page(int index) async {
    if (_closed || index < 0 || index >= _names.length) return null;
    try {
      final data = _archive.findFile(_names[index])?.readBytes();
      return data == null ? null : Uint8List.fromList(data);
    } catch (e) {
      logger.warning('Failed to read page $index: $e');
      return null;
    }
  }

  @override
  void close() {
    if (_closed) return;
    _closed = true;
    try {
      _stream.close();
    } catch (e) {
      logger.fine('Failed to close archive stream: $e');
    }
  }
}

/// The novel artifact is one concatenated text file; "pages" are lines.
class _TxtInner extends _Inner {
  _TxtInner(this._path);

  final String _path;
  List<String>? _lines;

  @override
  int get length => _lines?.length ?? 0;

  @override
  Future<List<String>> lines() async =>
      _lines ??= (await File(_path).readAsString()).split('\n');
}
