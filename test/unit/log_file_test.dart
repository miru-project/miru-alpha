import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/utils/core/log_file.dart';

void main() {
  late Directory dir;
  late File file;
  late LogFile log;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('miru_log');
    file = File('${dir.path}/miru.log');
    log = LogFile(file.path, flushDelay: const Duration(milliseconds: 20));
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test(
    'lines are written in a batch, repeats and URL queries dropped',
    () async {
      for (var i = 0; i < 30; i++) {
        log.add('T ', 'same');
      }
      log.add('T ', 'GET https://a.b/c?key=secret failed');
      expect(file.existsSync(), isFalse);

      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(
        file.readAsStringSync(),
        'T same\nT (repeated 29 more times)\nT GET https://a.b/c?… failed\n',
      );
    },
  );

  test('a severe line is on disk at once, a long one is cut', () {
    log.add('T ', 'x' * 100000, flushNow: true);
    expect(file.lengthSync(), lessThan(5000));
  });

  test('an oversized file shrinks and keeps the newest lines', () {
    file.writeAsStringSync('old line é\n' * 600000);
    log.add('T ', 'newest', flushNow: true);

    final text = file.readAsStringSync();
    expect(file.lengthSync(), lessThan(600 * 1024));
    expect(text, startsWith('old line'));
    expect(text, endsWith('T newest\n'));
  });
}
