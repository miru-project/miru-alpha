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
  int progress = 0,
  String package = 'test.pkg',
  proto.DownloadMediaType mediaType = proto.DownloadMediaType.mp4,
  proto.DownloadCategory category = proto.DownloadCategory.video,
  String error = '',
  String detailUrl = '',
}) => proto.DownloadProgress()
  ..taskId = id
  ..title = title
  ..status = status
  ..total = total
  ..progress = progress
  ..package = package
  ..key = 'ep$id'
  ..mediaType = mediaType
  ..category = category
  ..error = error
  ..detailUrl = detailUrl;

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

  group('seriesAndEpisodeOf', () {
    test('an episode name containing a dash survives the key match', () {
      // The title joins its segments with a dash, so an episode named
      // `episode-1` cannot be recovered from the title alone: the dash split
      // cuts inside it and leaves `episode` glued to the series. The task
      // KEY carries the segment names intact.
      final parts = seriesAndEpisodeOf(
        'detail-1-Fixture-episode-1',
        package: 'example',
        key: 'example_Fixture_episode-1',
      );
      expect(parts.series, 'detail-1');
      expect(parts.episode, 'episode-1');
    });

    test('a group name containing a dash survives the key match', () {
      final parts = seriesAndEpisodeOf(
        'TOUGEN ANKI-Arc-Episodes-Ep 1',
        package: 'example',
        key: 'example_Arc-Episodes_Ep 1',
      );
      expect(parts.series, 'TOUGEN ANKI');
      expect(parts.episode, 'Ep 1');
    });

    test('a key that does not match the title falls back to the split', () {
      final parts = seriesAndEpisodeOf(
        'Shangri-La Frontier--Ep 15',
        package: 'example',
        key: 'example_Other_Ep 15',
      );
      expect(parts.series, 'Shangri-La Frontier');
      expect(parts.episode, 'Ep 15');
    });
  });

  group('slotsFromActive', () {
    test('a dashed episode name keeps its own label on the slot', () {
      // The slot card is the series' face, so its unit label must be the
      // episode's real name — `1` (the dash-cut tail of `episode-1`) sent
      // the user to the wrong row.
      final task = _task(
        id: 1,
        title: 'detail-1-Fixture-episode-1',
        package: 'example',
        status: proto.DownloadStatus.DOWNLOADING,
      )..key = 'example_Fixture_episode-1';
      final slot = slotsFromActive([task]).single;
      expect(slot.title, 'detail-1');
      expect(slot.unitLabel, 'episode-1');
    });

    test('two running episodes of one series occupy ONE slot', () {
      // The card speaks for the SERIES: two episodes of one show running at
      // once produced two cards for the same show, so the hub claimed two
      // concurrency slots for a single series.
      final slots = slotsFromActive([
        _task(
          id: 1,
          title: 'detail-1-Fixture-episode-1',
          package: 'example',
          status: proto.DownloadStatus.DOWNLOADING,
        )..key = 'example_Fixture_episode-1',
        _task(
          id: 2,
          title: 'detail-1-Fixture-episode-2',
          package: 'example',
          status: proto.DownloadStatus.DOWNLOADING,
        )..key = 'example_Fixture_episode-2',
      ]);
      expect(slots.length, 1);
      expect(slots.single.title, 'detail-1');
    });

    test('a parked sibling counts toward the slot badge', () {
      // The sibling the app holds behind the running episode is the next to
      // start, so the card's badge counts it and the next-unit line names
      // it.
      final slots = slotsFromActive([
        _task(
          id: 1,
          title: 'detail-1-Fixture-episode-1',
          package: 'example',
          status: proto.DownloadStatus.DOWNLOADING,
        )..key = 'example_Fixture_episode-1',
        _task(
          id: 2,
          title: 'detail-1-Fixture-episode-2',
          package: 'example',
          status: proto.DownloadStatus.PAUSED,
        )..key = 'example_Fixture_episode-2',
      ]);
      expect(slots.length, 1);
      expect(slots.single.batchTotal, 2);
      expect(slots.single.nextUnitLabel, startsWith('episode-2'));
    });

    test('a paused row stays a slot card, never a queue row', () {
      // Pausing keeps the download in the Downloading section with its
      // pause state rendered where the user left it — moving it to the
      // queue below hid the work the user just stopped.
      final tasks = [
        _task(
          id: 1,
          title: 'A--Ep 01',
          status: proto.DownloadStatus.DOWNLOADING,
          detailUrl: 'd-1',
        ),
        _task(
          id: 2,
          title: 'B--Ep 01',
          status: proto.DownloadStatus.PAUSED,
          detailUrl: 'd-2',
        ),
        _task(
          id: 3,
          title: 'C--Ep 01',
          status: proto.DownloadStatus.QUEUED,
          detailUrl: 'd-3',
        ),
        _task(
          id: 4,
          title: 'D--Ep 01',
          status: proto.DownloadStatus.FAILED,
          detailUrl: 'd-4',
        ),
      ];
      // The running and the paused entries are both cards — the paused one
      // carries its pause state; the queued and failed ones are not cards.
      final slots = slotsFromActive(tasks);
      expect(slots.map((s) => s.id), ['1', '2']);
      expect(slots.first.paused, false);
      expect(slots.last.paused, true);
      // The queue holds only the waiting work, so the paused card is not
      // listed again below.
      expect(batchesFromActive(tasks).map((b) => b.title), ['C', 'D']);
    });

    test('a cap-shaped queue: the paused entry stays a Downloading card', () {
      // The reported case — the cap set to 3. The paused entry holds no
      // SLOT (the scheduler freed it when the transfer stopped), but it
      // must not vanish into the queue either: it is one of the section's
      // cards showing its pause state.
      final tasks = [
        _task(
          id: 1,
          title: 'A--Ep 01',
          status: proto.DownloadStatus.DOWNLOADING,
          detailUrl: 'd-1',
        ),
        _task(
          id: 2,
          title: 'B--Ep 01',
          status: proto.DownloadStatus.DOWNLOADING,
          detailUrl: 'd-2',
        ),
        _task(
          id: 3,
          title: 'C--Ep 01',
          status: proto.DownloadStatus.DOWNLOADING,
          detailUrl: 'd-3',
        ),
        _task(
          id: 4,
          title: 'D--Ep 01',
          status: proto.DownloadStatus.PAUSED,
          detailUrl: 'd-4',
        ),
      ];
      final slots = slotsFromActive(tasks);
      expect(slots.length, 4);
      expect(slots.where((s) => !s.paused).length, 3);
      expect(slots.last.paused, true);
      // Nothing is waiting for a slot, so Up Next is empty.
      expect(batchesFromActive(tasks), isEmpty);
    });

    test('progress comes from progress over total', () {
      final task = _task(id: 1, status: proto.DownloadStatus.DOWNLOADING)
        ..progress = 120000000;
      final slot = slotsFromActive([task]).single;
      expect(slot.progress, closeTo(0.3, 0.0001));
    });

    test('a converting slot names the state instead of the frozen pair', () {
      // FFmpeg emits no ticks, so a CONVERTING task's pair is frozen at its
      // final value (here 100%). The slot's meta line must say WHAT is
      // happening — 'Converting' — not print a percent the user will watch
      // not move for the whole conversion.
      final task = _task(id: 1, status: proto.DownloadStatus.CONVERTING)
        ..progress = 400000000;
      final slot = slotsFromActive([task]).single;
      expect(slot.metaText, 'download.status.converting'.i18n);
      expect(slot.metaText, isNot(contains('/')));
      expect(slot.metaText, isNot(contains('%')));
    });

    test('a converting slot carries no measured rate or eta', () {
      // The rate tracker only samples ticks; a conversion emits none, so its
      // slot must not inherit a stale speed figure from the download stage.
      final task = _task(id: 1, status: proto.DownloadStatus.CONVERTING)
        ..progress = 400000000;
      final slot = slotsFromActive([task]).single;
      expect(slot.rateText, isEmpty);
      expect(slot.etaText, isEmpty);
    });
  });

  group('batchesFromActive', () {
    test('groups queued and failed tasks by series', () {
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
        _task(
          id: 5,
          title: 'Series D--Ep 01',
          status: proto.DownloadStatus.PAUSED,
        ),
      ]);
      // Only the queued and failed series are queue work; the paused one
      // is a Downloading-section card, not Up Next content.
      expect(batches.map((b) => b.title), ['Series A', 'Series B']);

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

    test('a paused task is never queued work', () {
      // Pausing keeps the entry in the Downloading section with its pause
      // state; the queue below lists only what waits for a slot, so Up
      // Next has content only while the slots are full.
      final batches = batchesFromActive([
        _task(id: 1, title: 'Held--Ep 01', status: proto.DownloadStatus.PAUSED),
        _task(id: 2, title: 'Waiting--Ep 01'),
      ]);
      expect(batches.map((b) => b.title), ['Waiting']);
    });

    test('a batch holding a paused task is not queue work', () {
      // The whole ENTRY is paused, not the one task: the episodes behind
      // the paused one share its detail entry, so they count toward the
      // paused card's badge in Downloading — a queue row for the same
      // series is the work shown twice, which is what the user ruled out.
      final batches = batchesFromActive([
        _task(
          id: 1,
          title: 'Held--Ep 01',
          status: proto.DownloadStatus.PAUSED,
          detailUrl: 'd-1',
        ),
        _task(id: 2, title: 'Held--Ep 02', detailUrl: 'd-1'),
        _task(id: 3, title: 'Waiting--Ep 01', detailUrl: 'd-2'),
      ]);
      expect(batches.map((b) => b.title), ['Waiting']);
    });

    test(
      'heldBatchesFromActive lists the paused entries for the full queue',
      () {
        // The full queue lists everything, so the paused entry is listed
        // there marked paused rather than vanishing from every screen.
        final tasks = [
          _task(
            id: 1,
            title: 'Held--Ep 01',
            status: proto.DownloadStatus.PAUSED,
            detailUrl: 'd-1',
          ),
          _task(id: 2, title: 'Held--Ep 02', detailUrl: 'd-1'),
          _task(
            id: 4,
            title: 'Held--Ep 04',
            status: proto.DownloadStatus.FAILED,
            detailUrl: 'd-1',
            error: 'Link expired',
          ),
          _task(id: 3, title: 'Waiting--Ep 01', detailUrl: 'd-2'),
        ];
        final held = heldBatchesFromActive(tasks);
        expect(held.map((b) => b.title), ['Held']);
        expect(held.single.paused, isTrue);
        // The held batch carries the whole entry: its queued sibling and
        // its failed one ride along, so the Issues tab still sees a
        // failure inside a paused entry.
        expect(held.single.count, 3);
        expect(held.single.issues, 1);
        // The queue list and the held list never overlap: the entry is
        // listed by exactly one of them.
        expect(
          batchesFromActive(tasks).map((b) => b.id),
          isNot(contains(held.single.id)),
        );
      },
    );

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

  group('liveSampleFor', () {
    test('a converting task maps to the converting state, not downloading', () {
      // The sample the expanded sheet stamps with the live state is built
      // from the task itself; the old mapping folded CONVERTING into
      // `downloading`, so the row rendered a frozen
      // `100% · 34/34 · 0 MB/s` for the whole conversion and read as a
      // hung download.
      //
      // liveSampleFor matches the running task against the BATCH ID, which
      // carries the first task's series — so the converting task shares it
      // while the batch itself is built from a second, still-queued episode
      // (the adapter holds a running task out of the batches).
      final task = _task(
        id: 1,
        title: 'Series--Ep 01',
        status: proto.DownloadStatus.CONVERTING,
      )..progress = 400000000;
      final batch = batchesFromActive([_task(id: 2, title: 'Series--Ep 02')])
          .single;
      final sample = liveSampleFor([task], batch);
      expect(sample, isNotNull);
      expect(sample!.state, DownloadQueueSampleState.converting);
      // The identity survives the copy: the row's callbacks still resolve.
      expect(sample.id, '1');
      expect(sample.unit, 'Ep 01');
    });

    test('a downloading task still maps to the downloading state', () {
      final task = _task(id: 1, status: proto.DownloadStatus.DOWNLOADING)
        ..progress = 120000000;
      final batch = batchesFromActive([_task(id: 2, title: 'Series--Ep 02')])
          .single;
      final sample = liveSampleFor([task], batch);
      expect(sample!.state, DownloadQueueSampleState.downloading);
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
      // The unit word follows the row's category: video rows count in
      // episodes (download_chapter_terms_test pins the same value).
      expect(series.countLabel, '2 episodes');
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

  group('detail-entry grouping', () {
    // One detail page can register several download entries: A and B under
    // the same detail url, C under another. They are ONE queue — the
    // scheduler runs one task per detail entry — so the adapters must group
    // by `package|detailUrl`, never by the composed title.
    test('tasksForBatch joins A and B (same detail) and separates C', () {
      final a = _task(
        id: 1,
        title: 'Show A-GROUP-Ep 01',
        detailUrl: 'detail-1',
      );
      final b = _task(
        id: 2,
        title: 'Show B-GROUP-Ep 02',
        detailUrl: 'detail-1',
      );
      final c = _task(
        id: 3,
        title: 'Show C-GROUP-Ep 01',
        detailUrl: 'detail-2',
      );

      final abc = tasksForBatch([a, b, c], 'test.pkg|detail-1');
      expect(abc.map((t) => t.taskId), [1, 2]);

      final justC = tasksForBatch([a, b, c], 'test.pkg|detail-2');
      expect(justC.map((t) => t.taskId), [3]);
    });

    test('batchesFromActive groups same-detail entries under one batch id', () {
      final batches = batchesFromActive([
        _task(id: 1, title: 'Show A--Ep 01', detailUrl: 'detail-1'),
        _task(id: 2, title: 'Show B--Ep 02', detailUrl: 'detail-1'),
        _task(id: 3, title: 'Show C--Ep 01', detailUrl: 'detail-2'),
      ]);
      final byId = {for (final b in batches) b.id: b};
      expect(byId['test.pkg|detail-1']!.count, 2);
      expect(byId['test.pkg|detail-2']!.count, 1);
    });

    test('slotsFromActive yields one slot per detail entry, not per task', () {
      final slots = slotsFromActive([
        _task(
          id: 1,
          title: 'Show A--Ep 01',
          status: proto.DownloadStatus.DOWNLOADING,
          detailUrl: 'detail-1',
        ),
        _task(
          id: 2,
          title: 'Show B--Ep 02',
          status: proto.DownloadStatus.QUEUED,
          detailUrl: 'detail-1',
        ),
        _task(
          id: 3,
          title: 'Show C--Ep 01',
          status: proto.DownloadStatus.DOWNLOADING,
          detailUrl: 'detail-2',
        ),
      ]);
      expect(slots.length, 2);
    });

    test('a task without a detail url falls back to the title series key', () {
      final legacy = _task(id: 9, title: 'Legacy Show--Ep 01');
      expect(
        tasksForBatch([legacy], 'test.pkg|Legacy Show').map((t) => t.taskId),
        [9],
      );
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

    test('a live task stamps the row with real progress and the '
        'downloading state', () {
      // The scheduler parks a task as QUEUED until a slot frees, so the
      // stored row says "Queued" for a transfer that is running. The live
      // task is what the row must render: its bar, its percent and its
      // pause control all read from the task, not the DB row.
      final summary = seriesFromGroup(
        title: 'Series',
        downloads: [
          _row(
            id: 3,
            title: 'Series--Ep 03',
            status: proto.DownloadStatus.QUEUED,
          )..key = 'ep3',
        ],
        entrySizes: const {},
        active: [
          _task(
            id: 7,
            title: 'Series--Ep 03',
            status: proto.DownloadStatus.DOWNLOADING,
            progress: 120000000,
          )..key = 'ep3',
        ],
      );
      final ep = summary.episodes.single;
      expect(ep.state, OfflineEpisodeState.downloading);
      expect(ep.paused, false);
      expect(ep.savedBytes, 120000000);
      expect(ep.totalBytes, 400000000);
      expect(ep.progress, closeTo(0.3, 0.0001));
    });

    test('a held row with no live task reads as paused work', () {
      final summary = seriesFromGroup(
        title: 'Series',
        downloads: [
          _row(
            id: 4,
            title: 'Series--Ep 04',
            status: proto.DownloadStatus.PAUSED,
          )..key = 'ep4',
        ],
        entrySizes: const {},
      );
      final ep = summary.episodes.single;
      expect(ep.state, OfflineEpisodeState.downloading);
      expect(ep.paused, true);
    });

    test('the live task status wins over the stored row', () {
      // A row stored PAUSED whose task the scheduler has since re-queued is
      // waiting, not held — the row must offer no resume for work that is
      // already queued.
      final summary = seriesFromGroup(
        title: 'Series',
        downloads: [
          _row(
            id: 5,
            title: 'Series--Ep 05',
            status: proto.DownloadStatus.PAUSED,
          )..key = 'ep5',
        ],
        entrySizes: const {},
        active: [
          _task(id: 8, title: 'Series--Ep 05')..key = 'ep5',
        ],
      );
      final ep = summary.episodes.single;
      expect(ep.state, OfflineEpisodeState.queued);
      expect(ep.paused, false);
    });
  });

  group('runningBatchesFromActive', () {
    test('groups running tasks per series and numbers the slots in order', () {
      final running = runningBatchesFromActive([
        _task(
          id: 1,
          title: 'Series A--Ep 01',
          status: proto.DownloadStatus.DOWNLOADING,
        ),
        _task(
          id: 2,
          title: 'Series B--Ep 01',
          status: proto.DownloadStatus.CONVERTING,
        ),
        _task(
          id: 3,
          title: 'Series A--Ep 02',
          status: proto.DownloadStatus.QUEUED,
        ),
      ]);
      expect(running.length, 2);
      expect(running[0].title, 'Series A');
      expect(running[0].slotNumber, 1);
      expect(running[0].downloadingCount, 1);
      expect(running[0].expanded, isTrue);
      expect(running[1].title, 'Series B');
      expect(running[1].slotNumber, 2);
    });

    test('returns an empty list when nothing is running', () {
      expect(
        runningBatchesFromActive([
          _task(id: 1, status: proto.DownloadStatus.PAUSED),
        ]),
        isEmpty,
      );
    });
  });

  group('downloadingWithinCap', () {
    DownloadSlotItem slot(int id, bool paused) => DownloadSlotItem(
      id: '$id',
      title: 'Series $id',
      coverUrl: '',
      unitLabel: 'Ep 01',
      extLabel: 'Src',
      formatLabel: 'MP4',
      progress: 0.4,
      metaText: '40%',
      paused: paused,
      batchId: 'test.pkg|d-$id',
    );

    test('paused cards beyond the cap overflow into Up Next', () {
      // The user paused EVERYTHING (e.g. all entries held on an app
      // restart) — the Downloading section must still show at most the
      // cap they set, not one card per held entry.
      final slots = [
        slot(1, true),
        slot(2, true),
        slot(3, true),
        slot(4, true),
      ];
      final plan = downloadingWithinCap(slots, 2);
      expect(plan.shown.map((s) => s.id), ['1', '2']);
      expect(plan.overflow.map((s) => s.id), ['3', '4']);
    });

    test('running cards are never dropped to make room', () {
      final slots = [
        slot(1, false),
        slot(2, false),
        slot(3, true),
        slot(4, true),
      ];
      final plan = downloadingWithinCap(slots, 2);
      // The running pair fills the whole cap (the backend enforces the
      // real cap; the view never hides a live transfer) and BOTH paused
      // cards overflow.
      expect(plan.shown.map((s) => s.id), ['1', '2']);
      expect(plan.overflow.map((s) => s.id), ['3', '4']);
    });

    test('paused cards fill the room the running count leaves', () {
      final slots = [slot(1, false), slot(2, true), slot(3, true)];
      final plan = downloadingWithinCap(slots, 2);
      expect(plan.shown.map((s) => s.id), ['1', '2']);
      expect(plan.overflow.map((s) => s.id), ['3']);
    });

    test('a paused card inside the cap keeps its position', () {
      final slots = [slot(1, true), slot(2, false)];
      final plan = downloadingWithinCap(slots, 2);
      // The visual order is unchanged: the paused card the cap admits
      // stays where the user left it.
      expect(plan.shown.map((s) => s.id), ['1', '2']);
      expect(plan.overflow, isEmpty);
    });

    test('an uncapped call shows everything', () {
      final slots = [slot(1, true), slot(2, true), slot(3, true)];
      final plan = downloadingWithinCap(slots, 8);
      expect(plan.shown.length, 3);
      expect(plan.overflow, isEmpty);
    });
  });

  group('mergeSlottedBatches', () {
    test('a series with running and queued units becomes one slotted batch', () {
      final running = runningBatchesFromActive([
        _task(
          id: 1,
          title: 'Series A--Ep 01',
          status: proto.DownloadStatus.DOWNLOADING,
        ),
      ]);
      final queued = batchesFromActive([
        _task(
          id: 1,
          title: 'Series A--Ep 01',
          status: proto.DownloadStatus.DOWNLOADING,
        ),
        _task(id: 2, title: 'Series A--Ep 02'),
        _task(id: 3, title: 'Series B--Ep 01'),
      ]);
      // queued here is built only from the non-running tasks, as the host does
      final onlyQueued = queued.where((b) => b.title == 'Series B').toList();
      final merged = mergeSlottedBatches(running, [
        ...batchesFromActive([_task(id: 2, title: 'Series A--Ep 02')]),
        ...onlyQueued,
      ]);
      expect(merged.length, 2);
      final a = merged.firstWhere((b) => b.title == 'Series A');
      expect(a.slotNumber, 1);
      expect(a.count, 2);
      expect(a.downloadingCount, 1);
      // The running sample leads the sheet, the queued unit follows it.
      expect(a.samples.first.state, DownloadQueueSampleState.downloading);
      expect(a.samples.last.state, DownloadQueueSampleState.queued);
      expect(merged.last.title, 'Series B');
      expect(merged.last.slotNumber, isNull);
    });

    test('no slotted batches leaves the waiting list untouched', () {
      final queued = batchesFromActive([_task(id: 1)]);
      expect(mergeSlottedBatches(const [], queued), same(queued));
    });

    test('a running batch is never marked paused by its waiting side', () {
      // The waiting side's own flag reads "nothing of mine is running",
      // which is true of every WAITING batch — copying it onto the merged
      // card put a "Paused" badge on a card whose episode was mid-flight.
      final running = runningBatchesFromActive([
        _task(
          id: 1,
          title: 'Series A--Ep 01',
          status: proto.DownloadStatus.DOWNLOADING,
          detailUrl: 'd-1',
        ),
      ]);
      final merged = mergeSlottedBatches(running, [
        ...batchesFromActive([
          _task(id: 2, title: 'Series A--Ep 02', detailUrl: 'd-1'),
        ]),
      ]);
      final a = merged.firstWhere((b) => b.title == 'Series A');
      expect(a.slotNumber, 1);
      expect(a.paused, isFalse);
    });

    test('a running entry with a paused sibling stays unpaused', () {
      // The full queue merges the held batches in too: an entry that is
      // both RUNNING and holding a paused sibling is one card, and it is
      // running — the paused task rides along as one of its samples. All
      // three lists come from ONE task set, the way the host builds them.
      final tasks = [
        _task(
          id: 1,
          title: 'Series A--Ep 01',
          status: proto.DownloadStatus.DOWNLOADING,
          detailUrl: 'd-1',
        ),
        _task(id: 2, title: 'Series A--Ep 02', detailUrl: 'd-1'),
        _task(
          id: 3,
          title: 'Series A--Ep 03',
          status: proto.DownloadStatus.PAUSED,
          detailUrl: 'd-1',
        ),
      ];
      final merged = mergeSlottedBatches(runningBatchesFromActive(tasks), [
        ...batchesFromActive(tasks),
        ...heldBatchesFromActive(tasks),
      ]);
      final a = merged.firstWhere((b) => b.title == 'Series A');
      expect(a.slotNumber, 1);
      expect(a.paused, isFalse);
      // Nothing of the entry is lost: the running unit, the queued one
      // and the paused one all ride the one card.
      expect(a.count, 3);
    });

    test('a held batch with no running side rides the tail marked paused', () {
      final merged = mergeSlottedBatches(
        runningBatchesFromActive([
          _task(
            id: 1,
            title: 'Series A--Ep 01',
            status: proto.DownloadStatus.DOWNLOADING,
            detailUrl: 'd-1',
          ),
        ]),
        [
          ...batchesFromActive([
            _task(id: 2, title: 'Series B--Ep 01', detailUrl: 'd-2'),
          ]),
          ...heldBatchesFromActive([
            _task(
              id: 3,
              title: 'Series C--Ep 01',
              status: proto.DownloadStatus.PAUSED,
              detailUrl: 'd-3',
            ),
          ]),
        ],
      );
      expect(merged.map((b) => b.title), ['Series A', 'Series B', 'Series C']);
      expect(merged.last.paused, isTrue);
      expect(merged.last.slotNumber, isNull);
    });
  });
}
