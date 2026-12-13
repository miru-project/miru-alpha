// The slot card's batch identity: batch-level actions (Pause/Resume all,
// Cancel slot) resolve their tasks through `tasksForBatch(slot.batchId)` —
// the adapter's own entry key. A host that recomposed the id as
// `package|title` matched NOTHING when tasks carry a detail url (the
// reported dead "Resume all").
import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/ui/features/download/downloads_adapters.dart';

proto.DownloadProgress task({
  required int id,
  required String title,
  required String package,
  String detailUrl = '',
  required proto.DownloadStatus status,
  String key = '',
}) => proto.DownloadProgress()
  ..taskId = id
  ..title = title
  ..package = package
  ..detailUrl = detailUrl
  ..status = status
  ..key = key;

void main() {
  test(
    'slot.batchId matches the adapter grouping when detailUrl is present',
    () {
      final active = [
        task(
          id: 1,
          title: 'One Piece-Group-Ep 1004',
          package: 'rawkuma.com',
          detailUrl: 'https://example.org/detail',
          key: 'rawkuma.com_group_ep1004',
          status: proto.DownloadStatus.DOWNLOADING,
        ),
        task(
          id: 2,
          title: 'One Piece-Group-Ep 1005',
          package: 'rawkuma.com',
          detailUrl: 'https://example.org/detail',
          key: 'rawkuma.com_group_ep1005',
          status: proto.DownloadStatus.QUEUED,
        ),
      ];

      final slots = slotsFromActive(active);
      expect(slots, hasLength(1));
      final slot = slots.single;

      // The card's batchId IS the entry key — not `package|title`.
      expect(slot.batchId, 'rawkuma.com|https://example.org/detail');
      expect(slot.batchId, isNot('rawkuma.com|One Piece'));

      // The batch-level fan-out finds BOTH tasks through it.
      final siblings = tasksForBatch(active, slot.batchId);
      expect(siblings.map((t) => t.taskId), {1, 2});

      // The OLD recomposition matched nothing — the bug, pinned as a negative.
      expect(tasksForBatch(active, '${slot.package}|${slot.title}'), isEmpty);
    },
  );

  test('slot.batchId falls back to the title key when detailUrl is empty', () {
    final active = [
      task(
        id: 3,
        title: 'Frieren--Ep 10',
        package: 'ext.pkg',
        status: proto.DownloadStatus.DOWNLOADING,
      ),
    ];

    final slots = slotsFromActive(active);
    final slot = slots.single;
    expect(slot.batchId, 'ext.pkg|Frieren');
    expect(tasksForBatch(active, slot.batchId).single.taskId, 3);
  });
}
