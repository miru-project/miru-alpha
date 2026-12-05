import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/ui/features/download/downloads_adapters.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

proto.DownloadProgress _task({
  int id = 1,
  String title = 'Series-EP 01',
  proto.DownloadStatus status = proto.DownloadStatus.QUEUED,
  int total = 400000000,
  String package = 'test.pkg',
  proto.DownloadMediaType mediaType = proto.DownloadMediaType.mp4,
  proto.DownloadCategory category = proto.DownloadCategory.video,
  String error = '',
}) => proto.DownloadProgress()
  ..taskId = id
  ..title = title
  ..status = status
  ..total = total
  ..progress = 0
  ..package = package
  ..key = 'ep$id'
  ..mediaType = mediaType
  ..category = category
  ..error = error;

proto.Download _row({
  int id = 1,
  String title = 'Series-EP 01',
  proto.DownloadStatus status = proto.DownloadStatus.COMPLETED,
  String package = 'test.pkg',
  String detailUrl = 'https://example.com/series',
}) => proto.Download()
  ..id = id
  ..title = title
  ..status = status
  ..package = package
  ..detailUrl = detailUrl
  ..mediaType = proto.DownloadMediaType.mp4
  ..savePath = '/tmp/example.mp4';

Future<void> main() async {
  // The i18n extension reads the navigator key, which needs a live binding,
  // and warmUp loads the English table the adapter labels resolve through.
  TestWidgetsFlutterBinding.ensureInitialized();
  await I18nStatic.warmUp();

  group('splitTaskTitle', () {
    test('splits the composed series-group-episode title', () {
      final parts = splitTaskTitle('Shangri-La Frontier--Ep 15');
      expect(parts.series, 'Shangri-La Frontier');
      expect(parts.episode, 'Ep 15');
    });

    test('a title without a dash separator is its own series', () {
      final parts = splitTaskTitle('Standalone');
      expect(parts.series, 'Standalone');
      expect(parts.episode, 'Standalone');
    });
  });

  group('slotsFromActive', () {
    test('only running and converting rows occupy slots', () {
      // A PAUSED row is NOT a slot. The slot cards are the "what is
      // happening right now" block; a paused row is waiting, and it also
      // appears in the queue, so listing it in both places showed the
      // same download twice and pushed the hub's saved section below the
      // fold.
      final slots = slotsFromActive([
        _task(id: 1, status: proto.DownloadStatus.DOWNLOADING),
        _task(id: 2, status: proto.DownloadStatus.PAUSED),
        _task(id: 3, status: proto.DownloadStatus.QUEUED),
        _task(id: 4, status: proto.DownloadStatus.FAILED),
      ]);
      expect(slots.map((s) => s.id), ['1']);
      expect(slots.first.title, 'Series');
      expect(slots.first.paused, false);
    });

    test('progress comes from progress over total', () {
      final task = _task(id: 1, status: proto.DownloadStatus.DOWNLOADING)
        ..progress = 120000000;
      final slot = slotsFromActive([task]).single;
      expect(slot.progress, closeTo(0.3, 0.0001));
    });
  });

  group('batchesFromActive', () {
    test('groups queued, paused and failed tasks by series', () {
      final batches = batchesFromActive([
        _task(id: 1, title: 'Series A--Ep 01'),
        _task(id: 2, title: 'Series A--Ep 02'),
        _task(
          id: 3,
          title: 'Series B--Ep 01',
          status: proto.DownloadStatus.FAILED,
          error: 'segment missing',
        ),
        _task(
          id: 4,
          title: 'Series C--Ep 01',
          status: proto.DownloadStatus.COMPLETED,
        ),
      ]);
      expect(batches.length, 2);

      final a = batches.firstWhere((b) => b.title == 'Series A');
      expect(a.count, 2);
      expect(a.issues, 0);
      expect(a.sizeBytes, 800000000);

      final b = batches.firstWhere((b) => b.title == 'Series B');
      expect(b.issues, 1);
      expect(b.samples.single.state, DownloadQueueSampleState.expired);
      expect(b.samples.single.errorText, 'segment missing');
      expect(b.samples.single.url, '');
    });

    test('hls totals never read as byte sizes', () {
      final batches = batchesFromActive([
        _task(id: 1, mediaType: proto.DownloadMediaType.hls, total: 24),
      ]);
      // The label is the unit-aware one: "24 segments", never "24 B". The
      // raw byte field carries the backend's number as it stands, so the
      // LABEL is what must not be read as a byte size.
      expect(batches.single.sizeLabel, '24 segments');
      expect(batches.single.sizeLabel, isNot(contains('B')));
      expect(batches.single.formatLabel, 'HLS');
    });
  });

  group('libraryFromCompleted', () {
    test('groups finished rows by package and detail url', () {
      final entries = libraryFromCompleted(
        [
          _row(id: 1, title: 'Series--Ep 01'),
          _row(id: 2, title: 'Series--Ep 02'),
          _row(
            id: 3,
            title: 'Other--Ep 01',
            detailUrl: 'https://example.com/other',
          ),
          _row(
            id: 4,
            title: 'Series--Ep 03',
            status: proto.DownloadStatus.FAILED,
          ),
        ],
        entrySizes: const {
          'test.pkg|https://example.com/series': 800000000,
          'test.pkg|https://example.com/other': 400000000,
        },
      );
      expect(entries.length, 2);
      final series = entries.firstWhere((e) => e.title == 'Series');
      // The downloads namespace labels EVERY unit "chapters"
      // (download.episodes_count), matching the detail pages' terminology.
      expect(series.countLabel, '2 chapters');
      expect(series.sizeBytes, 800000000);
      expect(series.formatLabel, 'MP4');
    });

    test('a series spanning two media types reads Mixed', () {
      final hls = _row(id: 1, title: 'Series--Ep 01')
        ..mediaType = proto.DownloadMediaType.hls;
      final entries = libraryFromCompleted(
        [hls, _row(id: 2, title: 'Series--Ep 02')],
        entrySizes: const {'test.pkg|https://example.com/series': 0},
      );
      expect(entries.single.formatLabel, 'Mixed');
    });
  });

  group('requeue specs', () {
    test('slot and sample carry the source url for re-queue', () {
      final task = _task(id: 1, status: proto.DownloadStatus.DOWNLOADING)
        ..url = 'https://example.com/ep.mp4';
      final slot = slotsFromActive([task]).single;
      expect(slot.url, 'https://example.com/ep.mp4');

      final queued = _task(id: 2)..url = 'https://example.com/ep.mp4';
      final batches = batchesFromActive([queued]);
      expect(batches.single.samples.single.url, 'https://example.com/ep.mp4');
    });

    test('detailUrlForSeries recovers the url from a finished row', () {
      final history = [
        _row(id: 1, title: 'Series--Ep 01'),
        _row(
          id: 2,
          title: 'Other--Ep 01',
          detailUrl: 'https://example.com/other',
        ),
      ];
      expect(
        detailUrlForSeries(history, 'test.pkg', 'Series'),
        'https://example.com/series',
      );
      expect(detailUrlForSeries(history, 'test.pkg', 'Missing'), '');
    });
  });

  group('seriesFromGroup', () {
    test('maps row status onto episode states and sizes', () {
      final summary = seriesFromGroup(
        title: 'Series',
        downloads: [
          _row(id: 1, title: 'Series--Ep 01'),
          _row(
            id: 2,
            title: 'Series--Ep 02',
            status: proto.DownloadStatus.FAILED,
          ),
          _row(
            id: 3,
            title: 'Series--Ep 03',
            status: proto.DownloadStatus.QUEUED,
          ),
        ],
        entrySizes: const {'1': 400000000, '2': 0, '3': 0},
      );
      expect(summary.episodes.length, 3);
      expect(summary.downloadedCount, 1);
      expect(summary.queueCount, 2);
      expect(summary.savedBytes, 400000000);

      final first = summary.episodes.first;
      expect(first.num, 'Ep 01');
      expect(first.state, OfflineEpisodeState.downloaded);
      expect(first.savedBytes, 400000000);
      expect(summary.episodes[1].state, OfflineEpisodeState.expired);
      expect(summary.episodes[2].state, OfflineEpisodeState.queued);
    });
  });
}
