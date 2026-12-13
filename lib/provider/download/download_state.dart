/// The state of the live download pipeline.
///
/// Split out of the provider file so the notifier holds only the stateful
/// half and the shape of the state is readable on its own.
library;

import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/utils/download/download_rate.dart';
import 'package:miru_alpha/utils/network/network_type.dart';

class DownloadState {
  final List<proto.Download> history;
  final List<proto.DownloadProgress> active;
  final int page;
  final bool hasMore;

  /// Keys of episodes currently being fetched/resolved before download starts.
  final Set<String> preparingKeys;

  /// Per-category storage usage for the configured download path, including
  /// in-progress (temp) downloads. Null until the first stats fetch completes.
  final proto.StorageStats? storageStats;

  /// Actual on-disk size (bytes) of the configured temp download directory,
  /// computed by scanning the filesystem. This is the authoritative temp
  /// measurement for mobile (more accurate than progress-based estimates).
  final int tempStorageBytes;

  /// True while a later page of history is being fetched. Used by the
  /// paginated lists so they can show a spinner and avoid firing duplicate
  /// requests from repeated scroll notifications.
  final bool isLoadingMoreHistory;

  /// The live network class the gate last observed. The guardrail strip
  /// flips its readout (and the queue holds) when this changes.
  final NetworkType networkType;

  /// True when the device's interfaces do not satisfy the stored network
  /// policy: the queue HOLDS — no new task starts and failed tasks do not
  /// auto-retry. The guardrail strip names the policy in its hold text.
  final bool waitingForNetwork;

  /// The measured transfer rate of each running task, keyed by task id.
  ///
  /// The backend's progress row carries no speed and no ETA, so the rate is
  /// measured here from the stream ticks. A task with no measured rate is
  /// simply absent from the map.
  final Map<int, DownloadRate> rates;

  DownloadState({
    this.history = const [],
    this.active = const [],
    this.page = 1,
    this.hasMore = true,
    this.preparingKeys = const {},
    this.storageStats,
    this.tempStorageBytes = 0,
    this.isLoadingMoreHistory = false,
    this.rates = const {},
    this.networkType = NetworkType.unknown,
    this.waitingForNetwork = false,
  });

  DownloadState copyWith({
    List<proto.Download>? history,
    List<proto.DownloadProgress>? active,
    int? page,
    bool? hasMore,
    Set<String>? preparingKeys,
    proto.StorageStats? storageStats,
    int? tempStorageBytes,
    bool? isLoadingMoreHistory,
    Map<int, DownloadRate>? rates,
    NetworkType? networkType,
    bool? waitingForNetwork,
  }) {
    return DownloadState(
      history: history ?? this.history,
      active: active ?? this.active,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      preparingKeys: preparingKeys ?? this.preparingKeys,
      storageStats: storageStats ?? this.storageStats,
      tempStorageBytes: tempStorageBytes ?? this.tempStorageBytes,
      isLoadingMoreHistory: isLoadingMoreHistory ?? this.isLoadingMoreHistory,
      rates: rates ?? this.rates,
      networkType: networkType ?? this.networkType,
      waitingForNetwork: waitingForNetwork ?? this.waitingForNetwork,
    );
  }

  /// Finished downloads only.
  ///
  /// The backend history page mixes every stored row (queued, paused, failed,
  /// cancelled), so lists that show "completed" must filter rather than render
  /// [history] verbatim.
  List<proto.Download> get completed =>
      history.where((d) => d.status == proto.DownloadStatus.COMPLETED).toList();
}
