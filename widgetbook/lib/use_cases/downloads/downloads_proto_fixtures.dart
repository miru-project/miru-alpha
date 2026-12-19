import 'package:fixnum/fixnum.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/provider/download/download_sizes_provider.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/utils/download/download_rate.dart';
import 'package:miru_alpha/ui/features/download/downloads_adapters.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';

/// The catalog mounts the app's REAL downloads screens, so the fixtures
/// below are in the PROTO types — the shape the backend streams — and the
/// app's own adapters turn them into the view models.
///
/// The stories used to mount the view widgets with hand-built model objects.
/// That meant the catalog could drift from the app: the real screens' own
/// wiring (the providers, the adapters, the navigation callbacks) was never
/// exercised, so a story could look right while the shipping screen did
/// something else. Mounting the real screen and overriding only the DATA
/// keeps the catalog honest.

/// A finished download row, as the backend's history carries it.
proto.Download _historyRow({
  required int id,
  required String package,
  required String title,
  required String detailUrl,
  required String key,
  proto.DownloadStatus status = proto.DownloadStatus.COMPLETED,
  proto.DownloadCategory category = proto.DownloadCategory.video,
  proto.DownloadMediaType mediaType = proto.DownloadMediaType.mp4,
  String date = '2026-12-01T10:00:00Z',
}) {
  return proto.Download(
    id: id,
    package: package,
    title: title,
    detailUrl: detailUrl,
    key: key,
    status: status,
    category: category,
    mediaType: mediaType,
    // The size index keys the row by its save path, so the fixture path
    // must match the one the size fixture uses.
    savePath: '/downloads/$package/$key.mp4',
    date: date,
    priority: 0,
    url: ['https://example.com/$package/$key.mp4'],
  );
}

/// A queued or running task, as the backend's active stream carries it.
proto.DownloadProgress _activeTask({
  required int taskId,
  required String package,
  required String title,
  required String key,
  proto.DownloadStatus status = proto.DownloadStatus.QUEUED,
  proto.DownloadCategory category = proto.DownloadCategory.video,
  proto.DownloadMediaType mediaType = proto.DownloadMediaType.hls,
  int progress = 0,
  int total = 0,
  String error = '',
  String detailUrl = '',
}) {
  return proto.DownloadProgress(
    taskId: taskId,
    package: package,
    title: title,
    key: key,
    status: status,
    category: category,
    mediaType: mediaType,
    progress: progress,
    total: total,
    error: error,
    url: 'https://example.com/$package/$key.m3u8',
    names: ['$key.m3u8'],
    priority: 0,
    // The detail url is the QUEUE IDENTITY: the adapters group the pending
    // tasks into one batch per `package|detailUrl`, so two episodes of one
    // series share a url (one row) while two different series carry
    // different ones (two rows). A fixture that leaves it empty falls
    // back to the title, which is what collapsed the catalog's Up Next
    // list down to a single row.
    detailUrl: detailUrl,
  );
}

/// The download state the real screens read: the finished history and the
/// active queue.
DownloadState downloadStateFixture() {
  return DownloadState(
    // The measured rate for the running task.
    //
    // The rate is not on the backend's progress row — the app MEASURES it
    // from consecutive ticks. A static fixture has no ticks, so without
    // this the catalog's active card could never show the transfer speed
    // or the ETA that the real screen shows.
    rates: const {
      101: DownloadRate(
        bytesPerSecond: 4.8 * 1024 * 1024,
        secondsRemaining: 72,
      ),
    },
    history: [
      // Shangri-La Frontier: the saved series the Offline Library and the
      // series detail browse.
      _historyRow(
        id: 1,
        package: 'Miruro',
        title: 'Shangri-La Frontier - The Beginning of a Legend',
        detailUrl: 'https://example.com/series/shangri-la-frontier',
        key: 'slf-01',
      ),
      _historyRow(
        id: 2,
        package: 'Miruro',
        title: 'Shangri-La Frontier - Shadows of the Old Dungeon',
        detailUrl: 'https://example.com/series/shangri-la-frontier',
        key: 'slf-03',
      ),
      _historyRow(
        id: 3,
        package: 'Miruro',
        title: 'Shangri-La Frontier - The Hero\'s Trial',
        detailUrl: 'https://example.com/series/shangri-la-frontier',
        key: 'slf-07',
      ),
      // In-progress episodes of the SAME series, so the series detail shows
      // every state side by side instead of a three-row completed-only list.
      // The adapter builds episodes FROM history rows and only stamps live
      // state onto a row whose package|key matches an active task — so each
      // in-progress episode needs BOTH a row here AND its active task below.
      // The row status is what the DB holds when the task is created (it lags
      // the live task); the live task's status wins for display. These stay
      // MP4 like the series' completed rows (the default) so the summary card
      // reads one format and the queued total is a real byte figure — an HLS
      // (segment-count) row here would sum into the byte-formatted "queued"
      // line as nonsense and flip the format badge to "Mixed".
      _historyRow(
        id: 6,
        package: 'Miruro',
        title: 'Shangri-La Frontier - The Next Chapter',
        detailUrl: 'https://example.com/series/shangri-la-frontier',
        key: 'slf-04',
        status: proto.DownloadStatus.QUEUED,
      ),
      _historyRow(
        id: 7,
        package: 'Miruro',
        title: 'Shangri-La Frontier - The Guild Request',
        detailUrl: 'https://example.com/series/shangri-la-frontier',
        key: 'slf-05',
        status: proto.DownloadStatus.QUEUED,
      ),
      _historyRow(
        id: 8,
        package: 'Miruro',
        title: 'Shangri-La Frontier - The Paused Episode',
        detailUrl: 'https://example.com/series/shangri-la-frontier',
        key: 'slf-06',
        status: proto.DownloadStatus.QUEUED,
      ),
      _historyRow(
        id: 9,
        package: 'Miruro',
        title: 'Shangri-La Frontier - The Expired Link',
        detailUrl: 'https://example.com/series/shangri-la-frontier',
        key: 'slf-08',
        status: proto.DownloadStatus.FAILED,
      ),
      // A second series, so the library shows more than one entry.
      _historyRow(
        id: 4,
        package: 'Miruro',
        title: 'Solo Leveling - The Lone Warrior',
        detailUrl: 'https://example.com/series/solo-leveling',
        key: 'sl-04',
      ),
      _historyRow(
        id: 5,
        package: 'MangaDex',
        title: 'Delicious in Dungeon - The First Meal',
        detailUrl: 'https://example.com/series/delicious-in-dungeon',
        key: 'did-01',
        category: proto.DownloadCategory.manga,
        mediaType: proto.DownloadMediaType.media_type_manga,
      ),
    ],
    active: [
      // A running download, so the hub's slot cards show live progress.
      // MP4 + a byte-scale pair: the series' completed rows are MP4 and the
      // measured rate below is bytes/s, so a segment-count (HLS) pair here
      // would mismatch both and print a byte-formatted nonsense total.
      _activeTask(
        taskId: 101,
        package: 'Miruro',
        title: 'Shangri-La Frontier - The Next Chapter',
        key: 'slf-04',
        status: proto.DownloadStatus.DOWNLOADING,
        mediaType: proto.DownloadMediaType.mp4,
        progress: 268 * 1000 * 1000,
        total: 412 * 1000 * 1000,
        detailUrl: 'https://example.com/series/shangri-la-frontier',
      ),
      // A QUEUED episode in the same series, so the offline series view
      // shows multiple states side by side.
      _activeTask(
        taskId: 113,
        package: 'Miruro',
        title: 'Shangri-La Frontier - The Guild Request',
        key: 'slf-05',
        status: proto.DownloadStatus.QUEUED,
        mediaType: proto.DownloadMediaType.mp4,
        total: 405 * 1000 * 1000,
        detailUrl: 'https://example.com/series/shangri-la-frontier',
      ),
      // A PAUSED episode in the same series — part-way through, so the bar
      // and the resume control have real figures to show.
      _activeTask(
        taskId: 114,
        package: 'Miruro',
        title: 'Shangri-La Frontier - The Paused Episode',
        key: 'slf-06',
        status: proto.DownloadStatus.PAUSED,
        mediaType: proto.DownloadMediaType.mp4,
        progress: 180 * 1000 * 1000,
        total: 418 * 1000 * 1000,
        detailUrl: 'https://example.com/series/shangri-la-frontier',
      ),
      // A FAILED episode in the same series, so the series view shows the
      // expired state with its error treatment.
      _activeTask(
        taskId: 115,
        package: 'Miruro',
        title: 'Shangri-La Frontier - The Expired Link',
        key: 'slf-08',
        status: proto.DownloadStatus.FAILED,
        mediaType: proto.DownloadMediaType.mp4,
        total: 421 * 1000 * 1000,
        error: 'Link expired',
        detailUrl: 'https://example.com/series/shangri-la-frontier',
      ),
      // A running MANGA download. Its progress counter is a PAGE count (the
      // backend fetches the pages one at a time), so the slot card has to
      // read "13 / 14 pages" — a byte figure there would be nonsense. It is
      // in the fixture so the catalog can show the difference between the
      // two units.
      _activeTask(
        taskId: 109,
        package: 'MangaDex',
        title: 'Delicious in Dungeon - The First Meal',
        key: 'did-01',
        status: proto.DownloadStatus.DOWNLOADING,
        category: proto.DownloadCategory.manga,
        mediaType: proto.DownloadMediaType.media_type_manga,
        progress: 13,
        total: 14,
        detailUrl: 'https://example.com/series/delicious-in-dungeon',
      ),
      // The WAITING series — the Up Next list.
      //
      // Several SERIES, not several episodes: the queue groups the pending
      // tasks by `package|detailUrl`, so two episodes of one series are ONE
      // row. The catalog has to carry more than one series here, otherwise
      // the Up Next list renders a single row and the reorderable list —
      // the whole point of the section — is never exercised.
      //
      // The four series mirror the design reference's queue: a video, a
      // manga, a novel and a second video, so the section shows the unit
      // words ("episodes" / "chapters" / "volumes") side by side.
      _activeTask(
        taskId: 102,
        package: 'Miruro',
        title: 'Re:Zero - The Royal Selection',
        key: 'rz-01',
        status: proto.DownloadStatus.QUEUED,
        total: 320,
        detailUrl: 'https://example.com/series/re-zero',
      ),
      _activeTask(
        taskId: 103,
        package: 'Miruro',
        title: 'Re:Zero - Return by Death',
        key: 'rz-02',
        status: proto.DownloadStatus.QUEUED,
        total: 320,
        detailUrl: 'https://example.com/series/re-zero',
      ),
      _activeTask(
        taskId: 110,
        package: 'MangaDex',
        title: 'Delicious in Dungeon - The Second Meal',
        key: 'did-02',
        status: proto.DownloadStatus.QUEUED,
        category: proto.DownloadCategory.manga,
        mediaType: proto.DownloadMediaType.media_type_manga,
        total: 42,
        detailUrl: 'https://example.com/series/delicious-in-dungeon-queue',
      ),
      _activeTask(
        taskId: 111,
        package: 'NovelFire',
        title: 'Mushoku Tensei - The Journey Begins',
        key: 'mtv-01',
        status: proto.DownloadStatus.QUEUED,
        category: proto.DownloadCategory.novel,
        mediaType: proto.DownloadMediaType.media_type_novel,
        total: 6,
        detailUrl: 'https://example.com/series/mushoku-tensei',
      ),
      _activeTask(
        taskId: 112,
        package: 'Miruro',
        title: 'Solo Leveling - The Second Awakening',
        key: 'sl-09',
        status: proto.DownloadStatus.QUEUED,
        total: 18,
        detailUrl: 'https://example.com/series/solo-leveling',
      ),
      // A PAUSED batch. It has to be in the fixture: a paused item and a
      // queued item look identical without a state badge, so without this
      // row the catalog could never show that the two states differ.
      _activeTask(
        taskId: 108,
        package: 'Miruro',
        title: 'Frieren - The First-Class Mage',
        key: 'fr-09',
        status: proto.DownloadStatus.PAUSED,
        total: 356,
        detailUrl: 'https://example.com/series/frieren',
      ),
      // A failed task: the hub's attention banner and the queue's issue
      // badges both come from this one row.
      _activeTask(
        taskId: 104,
        package: 'Miruro',
        title: 'Mushoku Tensei - The Displacement Incident',
        key: 'mt-15',
        status: proto.DownloadStatus.FAILED,
        total: 388,
        error: 'Link expired',
        detailUrl: 'https://example.com/series/mushoku-tensei-failed',
      ),
      _activeTask(
        taskId: 105,
        package: 'Miruro',
        title: 'Mushoku Tensei - The Magic Lesson',
        key: 'mt-16',
        status: proto.DownloadStatus.FAILED,
        total: 390,
        error: 'Link expired',
        detailUrl: 'https://example.com/series/mushoku-tensei-failed',
      ),
      _activeTask(
        taskId: 106,
        package: 'Miruro',
        title: 'Mushoku Tensei - The Battle of the Mill',
        key: 'mt-17',
        status: proto.DownloadStatus.FAILED,
        mediaType: proto.DownloadMediaType.mp4,
        total: 392 * 1000 * 1000,
        error: 'Rate limited',
        detailUrl: 'https://example.com/series/mushoku-tensei-failed',
      ),
      // A second failed SERIES, so the attention banner has to name more
      // than one — that is the case where "which ones failed?" matters.
      _activeTask(
        taskId: 107,
        package: 'Miruro',
        title: 'Frieren - The Funeral',
        key: 'fr-08',
        status: proto.DownloadStatus.FAILED,
        total: 356,
        error: 'Link expired',
        detailUrl: 'https://example.com/series/frieren-failed',
      ),
    ],
    storageStats: proto.StorageStats(
      videoBytes: Int64(4308038656),
      mangaBytes: Int64(150994944),
      novelBytes: Int64(0),
      tempBytes: Int64(402653184),
      totalBytes: Int64(4861686784),
    ),
  );
}

/// The state of a downloads area that has NOTHING in it.
///
/// The empty state is where the app is judged most harshly — a bare
/// "No active downloads" line in a card wastes the whole screen and tells
/// the user nothing about what to do next. So the catalog needs to be able
/// to show that state, and it needs the REAL screen to render it, not a
/// hand-drawn mock.
///
/// It keeps the storage strip's data (the app shows free space whether or
/// not anything is downloading) but has no active tasks and no history, so
/// the hub's "Downloading", "Up Next" and "Recent Offline" sections all
/// land on their empty branch.
DownloadState emptyDownloadStateFixture() {
  return DownloadState(
    history: const [],
    active: const [],
    rates: const {},
    storageStats: proto.StorageStats(
      videoBytes: Int64(0),
      mangaBytes: Int64(0),
      novelBytes: Int64(0),
      tempBytes: Int64(0),
      totalBytes: Int64(0),
    ),
  );
}

/// The on-disk sizes for the finished rows.
///
/// The real notifier stats the saved files; the catalog cannot, so the
/// sizes come from the fixture. The keys follow the real index exactly:
/// `byRow` is keyed by the ROW ID (the series detail screen looks a row's
/// size up that way) and `byGroup` by `package|detailUrl` (the library
/// looks a series' total up that way).
DownloadSizeIndex downloadSizesFixture() {
  return const DownloadSizeIndex(
    byRow: {
      '1': 402653184,
      '2': 402653184,
      '3': 412316860,
      '4': 461373440,
      '5': 150994944,
    },
    byGroup: {
      'Miruro|https://example.com/series/shangri-la-frontier': 1217623428,
      'Miruro|https://example.com/series/solo-leveling': 461373440,
      'MangaDex|https://example.com/series/delicious-in-dungeon': 150994944,
    },
    // Poster art per series (`package|detailUrl`), served by the catalog's
    // loopback image proxy, so the library rows show covers like the design
    // instead of the letter placeholder.
    covers: {
      'Miruro|https://example.com/series/shangri-la-frontier':
          'https://picsum.photos/200/300?random=11',
      'Miruro|https://example.com/series/solo-leveling':
          'https://picsum.photos/200/300?random=12',
      'MangaDex|https://example.com/series/delicious-in-dungeon':
          'https://picsum.photos/200/300?random=13',
    },
  );
}

/// The on-disk sizes for a downloads area with nothing saved.
///
/// The real notifier stats the saved files; an empty area has none, so the
/// index is empty rather than absent.
DownloadSizeIndex emptyDownloadSizesFixture() {
  return const DownloadSizeIndex(byRow: {}, byGroup: {});
}

/// The rows the series detail screen fetches for one series.
List<proto.Download> seriesRowsFixture({
  String package = 'Miruro',
  String detailUrl = 'https://example.com/series/shangri-la-frontier',
}) {
  return downloadStateFixture().history
      .where((row) => row.package == package && row.detailUrl == detailUrl)
      .toList(growable: false);
}

/// The library entries the Offline Library shows, straight from the real
/// adapter so the story and the shipping screen agree.
List<DownloadLibraryEntry> libraryEntriesFixture() => libraryFromCompleted(
  downloadStateFixture().history,
  entrySizes: downloadSizesFixture().byGroup,
);
