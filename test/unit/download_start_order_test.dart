// The order the BACKEND gets when the user starts a waiting batch: the
// batch the user picked MUST lead it, or the backend's scheduler promotes
// some OTHER queued task into the freed slot (the press started the wrong
// download).
import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/provider/download/download_provider_helpers.dart';

proto.DownloadProgress _task(
  int id, {
  String detailUrl = '',
}) => proto.DownloadProgress()
  ..taskId = id
  ..title = 'Series $id - Ep $id'
  ..status = proto.DownloadStatus.QUEUED
  ..total = 100
  ..package = 'pkg'
  ..key = 'k$id'
  ..mediaType = proto.DownloadMediaType.mp4
  ..category = proto.DownloadCategory.video
  ..detailUrl = detailUrl;

void main() {
  test('starting a batch puts it FIRST in the backend order', () {
    // A (running), B, C queued — the user starts C from Up Next.
    final full = [_task(10), _task(3), _task(4), _task(5)];

    final order = backendOrderAfterStart(
      full: full,
      promotedIds: [3],
    );

    // C leads: the scheduler promotes the highest-priority QUEUED task.
    expect(order.first, 3);
  });

  test('the displaced occupant comes next, ahead of the other waiters', () {
    // A (running, the occupant), B, C queued — the user swaps C in for A.
    final full = [_task(1), _task(2), _task(3)];

    final order = backendOrderAfterStart(
      full: full,
      promotedIds: [3],
      displacedIds: [1],
    );

    // C starts now; A waits behind it (the sheet's hint says the displaced
    // occupant moves to #1 next); B keeps its place after them.
    expect(order, [3, 1, 2]);
  });

  test('a promoted batch with several episodes keeps them together', () {
    final full = [
      _task(1),
      _task(2, detailUrl: 'a'),
      _task(3, detailUrl: 'a'),
      _task(4),
    ];

    final order = backendOrderAfterStart(
      full: full,
      promotedIds: [2, 3],
    );

    // The batch's episodes lead, in their own order.
    expect(order.take(2), [2, 3]);
  });

  test('an empty promoted list leaves the order alone', () {
    final full = [_task(1), _task(2)];
    final order = backendOrderAfterStart(full: full, promotedIds: const []);
    expect(order, [1, 2]);
  });
}
