import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:path/path.dart' as path;

import '../store/storage_index.dart';
import 'log_file.dart';

final logger = Logger('Miru_alpha');

/// Reader scroll diagnostics (POS / JUMP / SLV / PROVIDER / SHELL /
/// window_track lines). Off by default; enable with
/// `flutter run --dart-define=READER_DIAGNOSTICS=true`. A const, so a
/// disabled release build tree-shakes the calls away.
const bool kReaderDiagnostics = bool.fromEnvironment(
  'READER_DIAGNOSTICS',
  defaultValue: false,
);

/// Dedicated sink for the reader's scroll tracing (POS / JUMP / SLV /
/// PROVIDER / SHELL / window_track). The gate lives here rather than at the
/// ~30 call sites.
///
/// A child logger is used instead of setting a child `Level` — package:logging
/// throws for non-root levels unless `hierarchicalLoggingEnabled` is set, and
/// flipping that globally changes [MiruLog]'s behaviour. When the flag is off
/// this is a single boolean check per call; when on, records still flow
/// through [Logger.root.onRecord] into miru.log.
final diagLogger = Logger('Miru_alpha.diag');

/// Emits [message] only when [kReaderDiagnostics] is on.
void diag(String message, [Object? error, StackTrace? stackTrace]) {
  if (!kReaderDiagnostics) return;
  diagLogger.fine(message, error, stackTrace);
}

class MiruLog {
  static final logFilePath = path.join(MiruDirectory.getDirectory, 'miru.log');
  static final coreLogFilePath = path.join(
    MiruDirectory.getDirectory,
    'miru_core.log',
  );
  static final coreCrashLogFilePath = path.join(
    MiruDirectory.getDirectory,
    'miru_core_crash.log',
  );
  static final crashLogFilePath = path.join(
    MiruDirectory.getDirectory,
    'miru_crash.log',
  );
  static final defaultLogFilePath = path.join(
    MiruDirectory.appSupportDirectory,
    'miru.log',
  );
  static bool hasInit = false;

  static const _level = kReaderDiagnostics ? Level.FINE : Level.INFO;

  // Write log to the dir that contains the executable file
  static void defaultError(Object error, StackTrace stack) {
    File(defaultLogFilePath)
        .writeAsStringSync('${error.toString()}\n${stack.toString()}');
  }

  static final _file = LogFile(logFilePath);

  static void _recordLog(LogRecord record) {
    try {
      final text = [
        record.message,
        ?record.error,
        ?record.stackTrace,
      ].join(' ');
      // Console: everything while developing, problems only in a release
      if (kDebugMode || record.level >= Level.WARNING) {
        debugPrint(
          '${record.loggerName} ${record.level.name}: ${LogFile.slim(text)}',
        );
      }
      if (!(MiruSettings.getSetting<bool>(SettingKey.saveLog) ?? true)) return;
      final time = record.time.toIso8601String().substring(0, 19);
      _file.add(
        '$time ${record.level.name} ${record.loggerName}: ',
        text,
        flushNow: record.level >= Level.SEVERE,
      );
    } catch (e, s) {
      debugPrint('Logging listener error: $e');
      debugPrint(s.toString());
      defaultError(e, s);
    }
  }

  /// Writes the waiting lines: app goes to the background, log export
  static void flush() {
    try {
      _file.flush();
    } catch (e) {
      debugPrint('Failed to write log to file: $e');
    }
  }

  static void ensureInitialized() {
    Logger.root.level = _level;
    Logger.root.onRecord.listen(_recordLog);
    hasInit = true;
  }

  static void initForIsolate(SendPort sendPort) {
    Logger.root.level = _level;
    Logger.root.onRecord.listen((record) {
      sendPort.send({
        'level': record.level.name,
        'message': record.message,
        'loggerName': record.loggerName,
        'time': record.time.toIso8601String(),
        'error': record.error?.toString(),
        'stackTrace': record.stackTrace?.toString(),
      });
    });
    hasInit = true;
  }

  static void recordCrash(
    Object error,
    StackTrace stack, {
    String source = 'flutter',
  }) {
    try {
      if (!(MiruSettings.getSetting<bool>(SettingKey.captureCrash) ?? true)) {
        return;
      }
      final entry =
          '[CRASH][$source] ${DateTime.now().toIso8601String()}\n'
          'error: $error\n'
          'stack:\n$stack\n'
          '----------------------------------------\n';
      LogFile.append(crashLogFilePath, utf8.encode(redactUrls(entry)));
    } catch (e, s) {
      debugPrint('Failed to record crash: $e');
      debugPrint(s.toString());
    }
  }

  /// all known log files that exist on disk
  static List<({String name, String path})> availableLogFiles() {
    final candidates = {
      'miru_alpha.log': logFilePath,
      'miru_core.log': coreLogFilePath,
      'miru_core_crash.log': coreCrashLogFilePath,
      'miru_crash.log': crashLogFilePath,
    };
    return [
      for (final e in candidates.entries)
        if (File(e.value).existsSync()) (name: e.key, path: e.value),
    ];
  }
}
