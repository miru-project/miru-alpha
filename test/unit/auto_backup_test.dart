import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/data/services/auto_backup.dart';
import 'package:path/path.dart' as p;

void main() {
  final now = DateTime(2026, 12, 31, 9);

  test('due by calendar day', () {
    const daily = AutoBackupInterval.daily;
    expect(daily.isDue(null, now), isTrue);
    expect(daily.isDue(DateTime(2026, 12, 31, 0, 1), now), isFalse);
    expect(daily.isDue(DateTime(2026, 12, 30, 23, 59), now), isTrue);
    expect(
      AutoBackupInterval.weekly.isDue(DateTime(2026, 12, 25), now),
      isFalse,
    );
    expect(
      AutoBackupInterval.weekly.isDue(DateTime(2026, 12, 24, 22), now),
      isTrue,
    );
    // clock was wrong once: must not wait for that date
    expect(daily.isDue(DateTime(2030), now), isTrue);
    expect(AutoBackupInterval.off.isDue(null, now), isFalse);
    expect(AutoBackupInterval.parse('junk'), AutoBackupInterval.off);
  });

  group('files', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('auto_backup'));
    tearDown(() => dir.deleteSync(recursive: true));
    Set<String> names() => {for (final f in dir.listSync()) p.basename(f.path)};

    test('keeps the newest, never touches files it did not write', () async {
      final other = 'miru-auto-2020-01-01-000000.mirubackup';
      File(p.join(dir.path, other)).writeAsStringSync('other device');
      var written = <String>[];
      for (var day = 1; day <= 7; day++) {
        final path = await AutoBackupFiles.write(dir.path, [
          day,
        ], DateTime(2026, 12, day, 8));
        written = await AutoBackupFiles.prune([...written, path]);
      }
      expect(written, hasLength(AutoBackupFiles.keep));
      expect(names(), {
        other,
        for (var day = 3; day <= 7; day++)
          'miru-auto-2026-12-0$day-080000.mirubackup',
      });
    });

    test('a missing folder fails and is not created', () async {
      final gone = p.join(dir.path, 'usb');
      await expectLater(
        AutoBackupFiles.write(gone, [1], now),
        throwsA(isA<FileSystemException>()),
      );
      expect(Directory(gone).existsSync(), isFalse);
    });
  });
}
