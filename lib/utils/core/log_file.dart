import 'dart:async';
import 'dart:convert';
import 'dart:io';

// Keep in step with pkg/logger/file.go in miru-core
const _maxFileSize = 1024 * 1024;
const _keepSize = _maxFileSize ~/ 2; // newest part kept by a trim
const _maxLine = 4 * 1024;
const _maxBuffer = 64 * 1024;

// Session ids and API keys travel in URL queries
final _urlQuery = RegExp(r'''(https?://[^\s?"'<>]+)\?[^\s"'<>]+''');

String redactUrls(String text) =>
    text.replaceAllMapped(_urlQuery, (m) => '${m[1]}?…');

/// One log file: lines are written in batches, repeats are collapsed and the
/// oldest half is dropped at 1 MB. The timer only runs while lines wait.
class LogFile {
  LogFile(this.path, {this.flushDelay = const Duration(seconds: 2)});

  final String path;
  final Duration flushDelay;

  final _buffer = StringBuffer();
  Timer? _timer;
  String? _last;
  int _repeats = 0;

  /// [head] (time, level) is not part of the repeat check.
  void add(String head, String text, {bool flushNow = false}) {
    final line = slim(text);
    if (line == _last) {
      _repeats++;
      return;
    }
    if (_repeats > 0) _buffer.writeln('$head(repeated $_repeats more times)');
    _last = line;
    _repeats = 0;
    _buffer.writeln('$head$line');
    if (flushNow || _buffer.length > _maxBuffer) {
      flush();
    } else {
      _timer ??= Timer(flushDelay, flush);
    }
  }

  static String slim(String text) {
    text = text.trimRight();
    if (text.length > _maxLine) {
      text =
          '${text.substring(0, _maxLine)}… (${text.length - _maxLine} chars cut)';
    }
    return redactUrls(text);
  }

  void flush() {
    _timer?.cancel();
    _timer = null;
    if (_buffer.isEmpty) return;
    final bytes = utf8.encode(_buffer.toString());
    _buffer.clear();
    append(path, bytes);
  }

  static void append(String path, List<int> bytes) {
    final file = File(path);
    final size = file.existsSync() ? file.lengthSync() : 0;
    if (size > 0 && size + bytes.length > _maxFileSize) {
      file.writeAsBytesSync(_tail(file, size));
    }
    file.writeAsBytesSync(bytes, mode: FileMode.append);
  }

  /// The newest [_keepSize] bytes, from the start of a line
  static List<int> _tail(File file, int size) {
    if (size <= _keepSize) return file.readAsBytesSync();
    final raf = file.openSync();
    try {
      raf.setPositionSync(size - _keepSize);
      final bytes = raf.readSync(_keepSize);
      return bytes.sublist(bytes.indexOf(0x0A) + 1);
    } finally {
      raf.closeSync();
    }
  }
}
