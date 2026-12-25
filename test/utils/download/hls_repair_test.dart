@Tags(['ffi'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/utils/download/download_utils.dart';
import 'package:miru_alpha/utils/download/ffmpeg_util.dart';
import 'package:path/path.dart' as p;

/// The convert step against the real native library. Segments come from the
/// ffmpeg CLI, named like the sources that disguise their video files.
void main() {
  late Directory dir;
  var hasCli = false;

  setUpAll(() async {
    dir = Directory.systemTemp.createTempSync('hls_repair');
    try {
      final run = await Process.run('ffmpeg', [
        ...'-v error -f lavfi -i testsrc2=s=160x90:r=24000/1001:d=40'.split(
          ' ',
        ),
        ...'-f lavfi -i sine=r=44100:d=40'.split(' '),
        // Open GOPs with a deep B pyramid: neighbouring segments overlap in
        // decode order, which the merge used to turn into a failure.
        ...'-c:v libx264 -preset ultrafast -g 48 -sc_threshold 0 -bf 8'.split(
          ' ',
        ),
        ...'-b_strategy 0 -x264-params b-pyramid=normal:open-gop=1'.split(' '),
        ...'-c:a aac -f hls -hls_time 4 -hls_list_size 0'.split(' '),
        '-hls_segment_filename',
        p.join(dir.path, 'src%d.ts'),
        p.join(dir.path, 'list.m3u8'),
      ]);
      hasCli = run.exitCode == 0;
    } on ProcessException {
      hasCli = false;
    }
  });
  tearDownAll(() => dir.deleteSync(recursive: true));

  /// Copies the generated segments into their own folder as "0.html", ...
  List<String> segments(String name) {
    final folder = Directory(p.join(dir.path, name))..createSync();
    const extensions = ['html', 'jpg mod=1', 'js', 'ico'];
    return [
      for (var i = 0; File(p.join(dir.path, 'src$i.ts')).existsSync(); i++)
        File(p.join(dir.path, 'src$i.ts'))
            .copySync(p.join(folder.path, '$i.${extensions[i % 4]}'))
            .path,
    ];
  }

  bool skipped() {
    if (!hasCli) markTestSkipped('needs an ffmpeg CLI with libx264');
    return !hasCli;
  }

  test('segments that overlap in decode order merge to full length', () async {
    if (skipped()) return;
    final files = segments('overlap');
    final out = p.join(dir.path, 'overlap.mp4');
    await DownloadUtils.requireReadableSegments(files, files.length);
    await FFMpegUtils.combineToMp4Async(files, out);

    final probe = await Process.run('ffprobe', [
      ...'-v error -show_entries format=duration -of csv=p=0'.split(' '),
      out,
    ]);
    final seconds = double.parse((probe.stdout as String).trim());
    expect(seconds, closeTo(40, 0.3));
  });

  test('a damaged segment is deleted so only it is downloaded again', () async {
    if (skipped()) return;
    final files = segments('damaged');
    File(files[3]).writeAsBytesSync(List.generate(20000, (i) => i * 7 % 251));

    await expectLater(
      DownloadUtils.requireReadableSegments(files, files.length),
      throwsA(isA<BrokenSegmentsException>()),
    );
    expect(File(files[3]).existsSync(), isFalse);
    expect(files.where((f) => File(f).existsSync()).length, files.length - 1);
  });

  test('a failed merge names the segment', () async {
    if (skipped()) return;
    final files = segments('named');
    File(files[2]).writeAsStringSync('not a video');
    await expectLater(
      FFMpegUtils.combineToMp4Async(files, p.join(dir.path, 'named.mp4')),
      throwsA(isA<MergeException>().having((e) => e.badInput, 'badInput', 2)),
    );
  });

  test('missing segments ask for a repair', () async {
    await expectLater(
      DownloadUtils.requireReadableSegments(const [], 5),
      throwsA(isA<BrokenSegmentsException>()),
    );
  });

  test('nothing readable is a failure, not an endless repair', () async {
    final a = File(p.join(dir.path, 'x0.ts'))..writeAsStringSync('nope');
    final b = File(p.join(dir.path, 'x1.ts'))..writeAsStringSync('nope');
    await expectLater(
      DownloadUtils.requireReadableSegments([a.path, b.path], 2),
      throwsA(isNot(isA<BrokenSegmentsException>())),
    );
    expect(a.existsSync() && b.existsSync(), isTrue);
  });
}
