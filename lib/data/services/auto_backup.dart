import 'dart:io';

import 'package:miru_alpha/data/services/backup_service.dart';
import 'package:path/path.dart' as p;

/// How often a backup is made by itself. The name is the stored value.
enum AutoBackupInterval {
  off(0),
  daily(1),
  weekly(7),
  monthly(30);

  const AutoBackupInterval(this.days);

  final int days;

  static AutoBackupInterval parse(String? name) =>
      values.asNameMap()[name] ?? off;

  /// Counts calendar days: opening the app a little earlier than yesterday
  /// must not skip a day.
  bool isDue(DateTime? last, DateTime now) {
    if (this == off) return false;
    if (last == null || last.isAfter(now)) return true;
    DateTime day(DateTime t) => DateTime.utc(t.year, t.month, t.day);
    return day(now).difference(day(last)).inDays >= days;
  }
}

/// The files of the automatic backup in the user's folder.
abstract final class AutoBackupFiles {
  static const keep = 5;

  static String fileName(DateTime now) {
    final time = now.toIso8601String();
    return 'miru-auto-${time.substring(0, 10)}-'
        '${time.substring(11, 19).replaceAll(':', '')}'
        '.${BackupService.extension}';
  }

  /// Path of the new file. Never creates [folder]: an unplugged drive must
  /// fail, not fill its mount point.
  static Future<String> write(
    String folder,
    List<int> bytes,
    DateTime now,
  ) async {
    if (!await Directory(folder).exists()) {
      throw FileSystemException('Backup folder is missing', folder);
    }
    final path = p.join(folder, fileName(now));
    // renamed when complete: no half file under a backup's name
    final part = File('$path.part');
    try {
      await part.writeAsBytes(bytes, flush: true);
      await part.rename(path);
    } catch (_) {
      if (await part.exists()) await part.delete();
      rethrow;
    }
    return path;
  }

  /// Deletes all but the newest [keep] of [written], oldest first, and returns
  /// what is left. Only ever given paths [write] returned: other files in the
  /// folder, another device's backups included, are not ours to delete.
  static Future<List<String>> prune(List<String> written) async {
    final extra = written.length - keep;
    if (extra <= 0) return written;
    final left = <String>[];
    for (final path in written.take(extra)) {
      try {
        final file = File(path);
        if (await file.exists()) await file.delete();
      } on FileSystemException {
        left.add(path); // next time
      }
    }
    return [...left, ...written.skip(extra)];
  }
}
