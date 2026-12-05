import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/ui/features/download/downloads_adapters.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/download/progress_unit.dart';

Future<void> main() async {
  // The i18n extension reads the navigator key, which needs a live binding,
  // and warmUp loads the English table the adapter labels resolve through.
  TestWidgetsFlutterBinding.ensureInitialized();
  await I18nStatic.warmUp();

  group('the progress unit', () {
    test('a video task counts bytes', () {
      expect(
        DownloadProgressUnit.forMediaType(proto.DownloadMediaType.mp4),
        DownloadProgressUnit.bytes,
      );
      expect(
        DownloadProgressUnit.forMediaType(proto.DownloadMediaType.torrent),
        DownloadProgressUnit.bytes,
      );
    });

    test('an HLS task counts segments', () {
      expect(
        DownloadProgressUnit.forMediaType(proto.DownloadMediaType.hls),
        DownloadProgressUnit.segments,
      );
    });

    test('a manga or novel task counts pages', () {
      expect(
        DownloadProgressUnit.forMediaType(
          proto.DownloadMediaType.media_type_manga,
        ),
        DownloadProgressUnit.pages,
      );
      expect(
        DownloadProgressUnit.forMediaType(
          proto.DownloadMediaType.media_type_novel,
        ),
        DownloadProgressUnit.pages,
      );
    });
  });

  group('formatDownloadProgress', () {
    test('a video pair reads as bytes', () {
      expect(
        formatDownloadProgress(
          248000000,
          396000000,
          proto.DownloadMediaType.mp4,
        ),
        '248 / 396 MB',
      );
    });

    test('an HLS pair reads as segments', () {
      expect(
        formatDownloadProgress(122, 144, proto.DownloadMediaType.hls),
        '122 / 144 segments',
      );
    });

    test(
      'a manga pair reads as pages — never as a byte figure',
      () {
        // The backend counts the pages it fetched for a page-list task
        // (`Total: len(urls)`), so "13 / 14" is a page count. Printing it
        // with a byte unit would read "13 / 14 B".
        expect(
          formatDownloadProgress(
            13,
            14,
            proto.DownloadMediaType.media_type_manga,
          ),
          '13 / 14 pages',
        );
      },
    );

    test('a novel pair reads as pages too', () {
      expect(
        formatDownloadProgress(
          3,
          5,
          proto.DownloadMediaType.media_type_novel,
        ),
        '3 / 5 pages',
      );
    });

    test('a single page reads in the singular', () {
      expect(
        formatDownloadProgress(
          1,
          1,
          proto.DownloadMediaType.media_type_manga,
        ),
        '1 / 1 page',
      );
    });

    test('a short HLS stream reads as parts', () {
      expect(
        formatDownloadProgress(4, 8, proto.DownloadMediaType.hls),
        '4 / 8 parts',
      );
    });
  });

  group('the queue batch', () {
    test('a manga batch sums PAGES, not bytes', () {
      final batch = batchesFromActive([
        proto.DownloadProgress()
          ..taskId = 1
          ..title = 'Series--Chapter 01'
          ..status = proto.DownloadStatus.QUEUED
          ..package = 'test.pkg'
          ..key = 'ch1'
          ..mediaType = proto.DownloadMediaType.media_type_manga
          ..category = proto.DownloadCategory.manga
          ..total = 120,
        proto.DownloadProgress()
          ..taskId = 2
          ..title = 'Series--Chapter 02'
          ..status = proto.DownloadStatus.QUEUED
          ..package = 'test.pkg'
          ..key = 'ch2'
          ..mediaType = proto.DownloadMediaType.media_type_manga
          ..category = proto.DownloadCategory.manga
          ..total = 100,
      ]).single;

      // The batch's size line must say "220 pages", not "220 B".
      expect(batch.sizeLabel, '220 pages');
      expect(batch.samples.first.sizeLabel, '120 pages');
    });

    test('an HLS batch shows its segment count, never a byte size', () {
      // Its counter is segments, so the row must say "24 segments" and not
      // "24 B".
      //
      // It used to show an EMPTY label, which made the row read
      // "2 items · — · Miruro": an em-dash where a real number belongs. The
      // backend counts the segments, and formatDownloadTotal knows that
      // unit, so the label carries the count.
      final batch = batchesFromActive([
        proto.DownloadProgress()
          ..taskId = 1
          ..title = 'Series--Ep 01'
          ..status = proto.DownloadStatus.QUEUED
          ..package = 'test.pkg'
          ..key = 'ep1'
          ..mediaType = proto.DownloadMediaType.hls
          ..category = proto.DownloadCategory.video
          ..total = 24,
      ]).single;

      expect(batch.sizeLabel, '24 segments');
      expect(batch.sizeLabel, isNot(contains('B')));
    });

    test('a video batch still reads as bytes', () {
      final batch = batchesFromActive([
        proto.DownloadProgress()
          ..taskId = 1
          ..title = 'Series--Ep 01'
          ..status = proto.DownloadStatus.QUEUED
          ..package = 'test.pkg'
          ..key = 'ep1'
          ..mediaType = proto.DownloadMediaType.mp4
          ..category = proto.DownloadCategory.video
          ..total = 400000000,
      ]).single;

      expect(batch.sizeLabel, '400 MB');
    });
  });

  group('the offline series episodes', () {
    test('a saved manga chapter keeps its page count', () {
      final summary = seriesFromGroup(
        title: 'Series',
        downloads: [
          proto.Download(
            id: 1,
            title: 'Series--Chapter 01',
            status: proto.DownloadStatus.COMPLETED,
            package: 'test.pkg',
            detailUrl: 'https://example.com/series',
            mediaType: proto.DownloadMediaType.media_type_manga,
            progress: [13, 14],
          ),
        ],
        entrySizes: const {'1': 0},
      );

      final episode = summary.episodes.single;
      expect(episode.pagesDone, 13);
      expect(episode.pagesTotal, 14);
      expect(episode.progress, closeTo(13 / 14, 0.0001));
    });

    test('a saved video chapter has no page count', () {
      final summary = seriesFromGroup(
        title: 'Series',
        downloads: [
          proto.Download(
            id: 1,
            title: 'Series--Ep 01',
            status: proto.DownloadStatus.COMPLETED,
            package: 'test.pkg',
            detailUrl: 'https://example.com/series',
            mediaType: proto.DownloadMediaType.mp4,
            progress: [400000000, 800000000],
          ),
        ],
        entrySizes: const {'1': 800000000},
      );

      final episode = summary.episodes.single;
      expect(episode.pagesDone, 0);
      expect(episode.pagesTotal, 0);
    });
  });
}
