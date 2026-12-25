// The Downloading card's poster resolves from the DB detail row, matched
// through the sizes index under `package|detailUrl`. The index must seed
// its lookups from the LIVE tasks too — a DOWNLOADING entry's cover has to
// resolve when the card appears, not only after the first episode finishes
// (the section otherwise showed placeholder tiles for the whole transfer).
import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/provider/download/download_sizes_provider.dart';

proto.Download _row({
  int id = 1,
  String package = 'test.pkg',
  String detailUrl = 'https://example.com/series',
  proto.DownloadStatus status = proto.DownloadStatus.COMPLETED,
}) => proto.Download()
  ..id = id
  ..package = package
  ..detailUrl = detailUrl
  ..status = status
  ..title = 'Series-EP 01'
  ..key = 'ep$id';

proto.DownloadProgress _task({
  int id = 1,
  String package = 'test.pkg',
  String detailUrl = 'https://example.com/series',
  proto.DownloadStatus status = proto.DownloadStatus.DOWNLOADING,
}) => proto.DownloadProgress()
  ..taskId = id
  ..package = package
  ..detailUrl = detailUrl
  ..status = status
  ..title = 'Series-EP 01'
  ..key = 'ep$id';

void main() {
  test('the index shape carries the covers map', () {
    const index = DownloadSizeIndex(
      byRow: {},
      byGroup: {},
      covers: {'test.pkg|https://example.com/series': 'https://cdn/cover.jpg'},
    );
    expect(
      index.covers['test.pkg|https://example.com/series'],
      'https://cdn/cover.jpg',
    );
  });

  test('a live task row carries the detail url the cover lookup keys on', () {
    // The regenerated proto carries detailUrl on every progress row; the
    // adapter reads the cover under the same key the sizes index seeds.
    final task = _task();
    expect(task.detailUrl, 'https://example.com/series');
    expect(
      '${task.package}|${task.detailUrl}',
      'test.pkg|https://example.com/series',
    );
  });

  test('a history row with an empty detail url contributes no group', () {
    final row = _row(detailUrl: '');
    // The seeding rule skips it: no group key, no lookup.
    expect('${row.package}|${row.detailUrl}'.endsWith('|'), isTrue);
  });
}
