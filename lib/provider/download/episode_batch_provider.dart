/// Batch download of one detail's episodes: resolves and queues them one by
/// one, in order. Outlives the dialog that started it.
library;

import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/provider/download/download_sheet_provider.dart';
import 'package:miru_alpha/provider/download/episode_download_provider.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/utils/network/download_wifi_gate.dart';

@immutable
class EpisodeBatch {
  const EpisodeBatch({
    this.running = false,
    this.total = 0,
    this.added = 0,
    this.failed = const {},
  });

  final bool running;
  final int total;
  final int added;

  /// Task keys that could not be queued in this run.
  final Set<String> failed;

  /// 1-based position of the episode being resolved.
  int get current => (added + failed.length + 1).clamp(0, total);

  EpisodeBatch copyWith({
    bool? running,
    int? total,
    int? added,
    Set<String>? failed,
  }) => EpisodeBatch(
    running: running ?? this.running,
    total: total ?? this.total,
    added: added ?? this.added,
    failed: failed ?? this.failed,
  );
}

final episodeBatchProvider = NotifierProvider.autoDispose
    .family<EpisodeBatchNotifier, EpisodeBatch, DetailRef>(
      EpisodeBatchNotifier.new,
    );

class EpisodeBatchNotifier extends Notifier<EpisodeBatch> {
  EpisodeBatchNotifier(this.detail);

  final DetailRef detail;
  final Queue<({DownloadTarget target, String quality})> _pending = Queue();

  /// What the last [add] asked for, for a retry.
  String lastQuality = '';

  @override
  EpisodeBatch build() => const EpisodeBatch();

  DownloadNotifier get _downloads => ref.read(downloadProvider.notifier);

  /// Queues [targets] in the given order; joins a running batch. False when
  /// the network policy holds new downloads.
  Future<bool> add(List<DownloadTarget> targets, {String quality = ''}) async {
    if (targets.isEmpty) return true;
    lastQuality = quality;
    final link = ref.keepAlive();
    var started = false;
    try {
      if (await downloadNetworkBlocked()) {
        showSimpleToast('download.held_by_policy'.i18n);
        return false;
      }
      for (final t in targets) {
        _pending.add((target: t, quality: quality));
        _downloads.startPreparing(t.rowKey);
      }
      if (state.running) {
        state = state.copyWith(total: state.total + targets.length);
        return true;
      }
      state = EpisodeBatch(running: true, total: targets.length);
      started = true;
      unawaited(_run().whenComplete(link.close));
      return true;
    } finally {
      if (!started) link.close();
    }
  }

  /// Drops what is not queued yet; the episode in progress finishes.
  void stop() {
    final dropped = _pending.length;
    for (final p in _pending) {
      _downloads.finishPreparing(p.target.rowKey);
    }
    _pending.clear();
    state = state.copyWith(total: state.total - dropped);
  }

  /// Forgets what failed: seen, not wanted again.
  void clearFailed() => state = state.copyWith(failed: const {});

  Future<void> _run() async {
    // sequential: gentle on the source, queue keeps the order
    while (_pending.isNotEmpty) {
      final (:target, :quality) = _pending.removeFirst();
      final provider = downloadSheetControllerProvider(target);
      final hold = ref.listen(provider, (_, _) {});
      try {
        final id = await ref
            .read(provider.notifier)
            .downloadUnattended(quality: quality);
        if (id < 0) {
          // policy flipped mid-run, already toasted
          state = state.copyWith(total: state.total - 1);
          stop();
        } else {
          state = state.copyWith(added: state.added + 1);
        }
      } catch (e, st) {
        logger.severe('batch download failed for ${target.watchUrl}: $e\n$st');
        state = state.copyWith(failed: {...state.failed, target.rowKey});
      } finally {
        hold.close();
        _downloads.finishPreparing(target.rowKey);
      }
    }
    state = state.copyWith(running: false);
    final failed = state.failed.length;
    if (failed > 0) {
      showSimpleToast(
        'detail.batch_result'.i18n.fill({
          'count': '${state.added}',
          'failed': '$failed',
        }),
        4,
      );
    } else if (state.added > 0) {
      showSimpleToast(
        'detail.batch_added'.i18n.fill({'count': '${state.added}'}),
        2,
      );
    }
  }
}
