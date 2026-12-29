import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/event_service.dart';
import 'package:miru_alpha/miru_core/grpc_client.dart';
import 'package:miru_alpha/miru_core/grpc_failure.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/utils/download/download_slots.dart';
import 'package:miru_alpha/utils/download/download_utils.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/utils/download/download_rate.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/network/download_wifi_gate.dart';
import 'package:miru_alpha/utils/network/network_type.dart';
import 'package:miru_alpha/provider/download/download_provider_helpers.dart';
import 'package:miru_alpha/provider/download/download_requeue_service.dart';
// The prefixed import avoids the name clash with the provider's own
// `requeueDownload` method.
import 'package:miru_alpha/provider/download/download_requeue_service.dart'
    as requeue;
import 'package:miru_alpha/provider/download/download_state.dart';
import 'package:miru_alpha/provider/download/download_storage_service.dart';
import 'package:miru_alpha/utils/store/settings_revision_provider.dart';
// The prefixed import is for the forwarders below: the class's own static
// methods shadow the top-level names inside the class body, so calling the
// unprefixed one there would recurse.
import 'package:miru_alpha/provider/download/download_provider_helpers.dart'
    as helpers;
import 'package:miru_alpha/provider/download/download_series_identity.dart';
import 'package:path/path.dart' as p;
import 'package:riverpod_annotation/riverpod_annotation.dart';

// The status extension and the pure helpers live beside the provider; the
// export keeps them reachable through the provider's own import.
export 'package:miru_alpha/provider/download/download_provider_helpers.dart'
    show DownloadStatusX;
export 'package:miru_alpha/provider/download/download_state.dart'
    show DownloadState;

part 'download_provider.g.dart';

@Riverpod(keepAlive: true)
class DownloadNotifier extends _$DownloadNotifier {
  StreamSubscription? _subscription;
  StreamSubscription<NetworkType>? _networkSubscription;
  final Set<String> _processedTasks = {};

  /// Repair rounds used per task key, see [_repairSegments].
  final Map<String, int> _segmentRepairs = {};

  /// User-defined task order from drag reordering. Preserved across stream
  /// updates so progress ticks never reset the visual order.
  List<int> _userOrderedTaskIds = [];

  /// When true the user is mid-drag; stream updates must not replace [active]
  /// because that would cancel the ReorderableListView gesture.
  bool _dragInProgress = false;

  /// The hold the network gate last ENFORCED, so a gate re-evaluation that
  /// lands the same verdict (a flapping interface, a settings revision with
  /// no policy change) does not pause/fill the queue again.
  bool? _networkHeldEnforced;

  /// The tasks the network hold STOPPED, so releasing the hold resumes
  /// exactly those and nothing else.
  ///
  /// Without the set, the release filled every free slot with whatever was
  /// paused — which at STARTUP started the queue the user had left
  /// waiting. The app began downloading on its own. A launch must come
  /// back held; only an explicit action starts the queue.
  final Set<int> _parkedByNetworkHold = {};

  Timer? _pollTimer;

  /// The 1s/3s backend confirm reads scheduled after a state-changing
  /// action. Tracked so [build]'s onDispose can cancel them: left pending,
  /// they outlive the container, fire against a dead ref, and stall the
  /// test runner's shutdown.
  final List<Timer> _confirmRefreshTimers = [];

  /// Tracks previous status of each task to detect status transitions.
  /// Used to detect torrent/magnet download failures.
  final Map<int, proto.DownloadStatus> _previousStatuses = {};

  /// Measures the transfer rate of the running downloads.
  ///
  /// The backend's progress row carries no speed and no ETA, so the rate is
  /// measured from the stream ticks the app already receives.
  final DownloadRateTracker _rateTracker = DownloadRateTracker();

  @override
  AsyncValue<DownloadState> build() {
    _init();

    _startNetworkWatch();
    ref.listen(settingsRevisionProvider, (_, _) {
      unawaited(_evaluateNetworkGate());
    });
    // The gate also has to re-run when the SETTING changes: flipping the
    // network policy is a user action with no connectivity event behind it,
    // so without this the strip — and the hold it advertises — stays on the
    // old policy until the network itself changes.
    ref.onDispose(() {
      _subscription?.cancel();
      _networkSubscription?.cancel();
      _pollTimer?.cancel();
      _cancelConfirmRefreshes();
    });

    return const AsyncLoading();
  }

  /// Refreshes the cached storage stats from the backend and updates state.
  Future<void> refreshStorageStats() async {
    final currentState = state.value;
    if (currentState == null) return;
    final downloadPath = MiruSettings.getSettingSync<String>(
      SettingKey.downloadPath,
    );
    final stats = await fetchStorageStats(downloadPath);
    final tempBytes = await scanTempDownloadDirBytes();
    // The refresh can outlive the provider (container tear-down) — never
    // touch state on a dead ref.
    if (!ref.mounted) return;
    final updated = currentState.copyWith(
      storageStats: stats,
      tempStorageBytes: tempBytes,
    );
    if (state.value != null) state = AsyncData(updated);
  }

  /// Mark drag start/end so stream updates can skip list replacement.
  void setDragging(bool dragging) {
    _dragInProgress = dragging;
  }

  /// Sort [tasks] by [_userOrderedTaskIds], appending unknowns at the end.
  /// Also syncs [_userOrderedTaskIds] so completed / cancelled tasks drop out.
  List<proto.DownloadProgress> _sortActiveByOrder(
    Iterable<proto.DownloadProgress> tasks,
  ) {
    final activeTasks = tasks.where((e) => e.status.isActive).toList();
    final taskMap = {for (final t in activeTasks) t.taskId: t};
    final ordered = <proto.DownloadProgress>[];

    for (final id in _userOrderedTaskIds) {
      final task = taskMap.remove(id);
      if (task != null) ordered.add(task);
    }

    ordered.addAll(taskMap.values);

    _userOrderedTaskIds = ordered.map((t) => t.taskId).toList();
    return ordered;
  }

  /// The core boots asynchronously after the UI is interactive, so the first
  /// build can land inside the connection window — a refused call there is
  /// expected, not fatal, and must not strand the page in an error state.
  static const _initMaxAttempts = 4;

  Future<void> _init() async {
    for (var attempt = 1; attempt <= _initMaxAttempts; attempt++) {
      try {
        await _fetchInitialData();
        // The fetch can outlive the provider (invalidation, container tear
        // down) — never touch state or streams on a dead ref.
        if (!ref.mounted) return;
        _startStream();
        // The concurrency cap is NOT pushed on connect.
        //
        // It used to be, to reconcile the app's setting with the backend's
        // copy — but the push is not a neutral write: the backend's
        // SetMaxConcurrent ends in scheduleDownloads(), so pushing the cap
        // on connect PROMOTED the waiting tasks and the app started
        // downloading on launch. The user asked for the opposite: a launch
        // must come back held, and only an explicit action (a cap change, a
        // row's play) may start the queue.
        //
        // The reconcile is not lost: the backend loads its own persisted
        // cap on Init (loadMaxConcurrent), and the slider pushes the app's
        // value on every change, so the two stores agree again the moment
        // the user touches the setting.
        return;
      } catch (e, stack) {
        if (!ref.mounted) return;
        if (attempt == _initMaxAttempts) {
          logger.severe(
            'Failed to initialize downloads after $attempt attempts',
            e,
            stack,
          );
          state = AsyncError(e, stack);
          return;
        }
        logger.warning('Download init attempt $attempt failed, retrying: $e');
        await Future<void>.delayed(Duration(seconds: 2 * attempt));
      }
    }
  }

  Future<void> _fetchInitialData() async {
    final historyFuture = fetchHistoryPage(1);
    final statusFuture = MiruGrpcClient.downloadClient.getDownloadStatus(
      proto.GetDownloadStatusRequest(),
    );

    final results = await Future.wait<Object>([historyFuture, statusFuture]);
    final historyPage = results[0] as DownloadHistoryPage;
    final statusRes = results[1] as proto.GetDownloadStatusResponse;

    final allTasks = statusRes.downloadStatus.values;

    final activeTasks = filterActive(allTasks);
    // The wire is a protobuf MAP (no order), so the seed is deterministic:
    // running entries first, then the rest, each by task id.
    _userOrderedTaskIds = seedOrderFor(activeTasks);

    // Populate previous statuses to avoid showing toasts for tasks
    // that were already in a terminal state when the app started.
    for (final task in allTasks) {
      _previousStatuses[task.taskId] = task.status;
    }

    final downloadPath = MiruSettings.getSettingSync<String>(
      SettingKey.downloadPath,
    );
    final stats = await fetchStorageStats(downloadPath);
    final tempBytes = await scanTempDownloadDirBytes();

    state = AsyncData(
      DownloadState(
        history: historyPage.downloads,
        active: activeTasks,
        page: 1,
        hasMore: historyPage.hasMore,
        storageStats: stats,
        tempStorageBytes: tempBytes,
      ),
    );

    // The startup gate evaluation (below, in [_startNetworkWatch]) fires
    // before this first AsyncData lands, so the early-return in
    // [_evaluateNetworkGate] discarded it — a device that starts on mobile
    // data under a wifi-only policy kept waitingForNetwork=false until the
    // network changed. Re-evaluate once the state exists.
    unawaited(_evaluateNetworkGate());

    for (final download in allTasks) {
      if (isProcessingStatus(download.status)) {
        _processDownload(download);
      }
    }

    // Periodic poll to keep progress fresh — covers gaps where the event
    // stream misses ticks or the backend delays progress updates.
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      refreshActiveStatus();
    });
  }

  // ---- Wi-Fi-only gate -------------------------------------------------

  /// Re-evaluates the network-policy hold and updates the state's fields.
  ///
  /// The gate is APP-SIDE on purpose: the backend has no connectivity sense,
  /// so "which interfaces may download" can only be enforced where the
  /// queueing decisions are made — here, before a task starts or a failed
  /// one retries.
  Future<void> _evaluateNetworkGate() async {
    final policy = downloadNetworkPolicy();
    // A platform without the connectivity plugin (a bare test host) must
    // hold under the conservative policy, not throw an unhandled error out
    // of the provider's init.
    final NetworkType type;
    try {
      type = await NetworkWatcher.current();
    } catch (_) {
      debugPrint('Downloads: network type unavailable, treating as unknown');
      return;
    }
    final waiting = !NetworkWatcher.allowedBy(type, policy);
    final current = state.value;
    if (current == null) return;
    final changed =
        current.networkType != type || current.waitingForNetwork != waiting;
    state = AsyncData(
      current.copyWith(networkType: type, waitingForNetwork: waiting),
    );
    // The hold is enforced on EVERY transition of the verdict, not only
    // when the strip's fields change: the network is the thing that moves,
    // and a device that walks out of wifi must stop its transfers whether
    // or not the reported type string happened to change.
    if (changed || _networkHeldEnforced != waiting) {
      _networkHeldEnforced = waiting;
      await _enforceNetworkHold(waiting);
    }
    if (waiting) {
      logger.info(
        'Downloads held: policy is ${policy.name} and the device '
        'is on ${type.name}',
      );
    }
  }

  /// Stops (or releases) the transfers the network policy allows.
  ///
  /// HELD: the running transfers the current interfaces forbid are stopped,
  /// exactly the way a shrinking cap stops them — they land in Paused (held
  /// work the user can resume), which is the state the hub already shows.
  /// Without this the gate only ADVISORY (a strip and a refusal at enqueue
  /// time), so a walk out of wifi kept downloading over mobile data until
  /// the user noticed.
  ///
  /// RELEASED: only the work THIS hold parked takes the free slots back —
  /// the same fill a cap raise performs, but for the entries the hold
  /// stopped, and nothing else.
  ///
  /// The "nothing else" matters at STARTUP: the gate evaluates the policy
  /// on every launch, and a release that filled the slots unconditionally
  /// STARTED the queue the user had left waiting — the app began
  /// downloading on its own. A launch must come back held; only an
  /// explicit action (the row's play, a cap change) starts the queue.
  Future<void> _enforceNetworkHold(bool waiting) async {
    if (!ref.mounted) return;
    if (waiting) {
      Iterable<proto.DownloadProgress> live;
      try {
        final statusRes = await MiruGrpcClient.downloadClient.getDownloadStatus(
          proto.GetDownloadStatusRequest(),
        );
        if (!ref.mounted) return;
        live = statusRes.downloadStatus.values;
      } catch (e) {
        logger.warning(
          'reading download status for the network hold failed: $e',
        );
        live = state.value?.active ?? const [];
      }
      final forbidden = runningTasksForbiddenByNetwork(
        live,
        state.value?.networkType ?? NetworkType.unknown,
        downloadNetworkPolicy(),
      );
      for (final task in forbidden) {
        try {
          await MiruGrpcClient.downloadClient.pauseDownload(
            proto.PauseDownloadRequest()..taskId = task.taskId,
          );
          _optimisticallyUpdateStatus(task.taskId, proto.DownloadStatus.PAUSED);
          // Remember what this hold stopped: the release resumes exactly
          // these, never the whole paused queue.
          _parkedByNetworkHold.add(task.taskId);
        } catch (e) {
          logger.warning(
            'network hold: pausing task ${task.taskId} failed: $e',
          );
        }
      }
      if (forbidden.isNotEmpty) {
        logger.info(
          'Network hold stopped ${forbidden.length} running transfer(s)',
        );
        _scheduleConfirmRefreshes();
      }
      return;
    }
    // The network is allowed again: the work the hold parked takes the free
    // slots back, in the order the user left it — and ONLY that work.
    //
    // The general fill would also resume the entries the user had paused
    // by hand, which at startup started a queue nobody asked to start.
    if (_parkedByNetworkHold.isEmpty) return;
    final parked = _parkedByNetworkHold.toSet();
    _parkedByNetworkHold.clear();
    await _fillFreeSlots(maxConcurrent, onlyTaskIds: parked);
  }

  void _startNetworkWatch() {
    // Initial evaluation once the first state lands; the gate writes into
    // the existing AsyncData rather than fighting the loading state.
    Future.microtask(_evaluateNetworkGate);
    _networkSubscription?.cancel();
    _networkSubscription = NetworkWatcher.stream.listen(
      (_) => _evaluateNetworkGate(),
    );
  }

  void _startStream() {
    _subscription = miruEventService.downloadStream.listen((status) {
      final allTasks = status.values;

      // Merge incoming data with the current state so that the stream never
      // regresses progress (e.g. backend re-sends a stale tick with
      // progress=0 right after the app recovers a task that already had
      // progress=50).  We keep the higher progress value as long as the
      // task's status hasn't moved to a terminal state.
      final merged = _mergeProgress(allTasks);

      final sortedActive = _sortActiveByOrder(merged);

      // Measure the transfer rate of every task from this tick. A task that
      // is no longer running is forgotten, so a re-queued task never reports
      // the old task's rate.
      final rates = <int, DownloadRate>{};
      for (final task in merged) {
        final isHls = task.mediaType == proto.DownloadMediaType.hls;
        // An HLS task's counter is SEGMENTS, not bytes, so its total is not
        // a byte total either.
        if (!isHls) _rateTracker.setTotal(task.taskId, task.total);
        final rate = _rateTracker.record(
          taskId: task.taskId,
          progress: task.progress,
          bytes: !isHls,
          running:
              task.status == proto.DownloadStatus.DOWNLOADING ||
              task.status == proto.DownloadStatus.CONVERTING,
        );
        if (rate.isKnown) rates[task.taskId] = rate;
      }

      // While the user is dragging, never replace the active list – doing so
      // rebuilds the ReorderableListView and cancels the in-flight gesture.
      // The sorted list is stored so the next non-drag update picks it up.
      if (!_dragInProgress) {
        state.whenData((currentState) {
          state = AsyncData(
            currentState.copyWith(active: sortedActive, rates: rates),
          );
        });
      }

      for (final download in merged) {
        if (isProcessingStatus(download.status)) {
          _processDownload(download);
        }
      }

      _handleStatusTransitions(merged);
    });
  }

  /// Detects download status transitions and shows notifications.
  /// Called from the stream handler to log and show snackbar when a
  /// download fails or completes. Handles ALL media types.
  void _handleStatusTransitions(Iterable<proto.DownloadProgress> tasks) {
    for (final task in tasks) {
      final previousStatus = _previousStatuses[task.taskId];
      _previousStatuses[task.taskId] = task.status;

      if (task.status == proto.DownloadStatus.FAILED &&
          previousStatus != null &&
          previousStatus != proto.DownloadStatus.FAILED) {
        final urlInfo = task.url.isNotEmpty ? task.url : 'N/A';
        final errorInfo = task.error.isNotEmpty ? task.error : 'Unknown reason';
        logger.severe(
          'Download failed: ${task.title} '
          '(taskId: ${task.taskId}, mediaType: ${task.mediaType})\n'
          '  URL: $urlInfo\n'
          '  Reason: $errorInfo',
        );
        showSimpleToast(
          'download.failed_toast'.i18n.fill({
            'title': task.title,
            'reason': errorInfo,
          }),
        );
        // The segments of a failed HLS task stay: Retry downloads only what
        // is missing. Cancelling or removing the task deletes them.
        if (task.mediaType != proto.DownloadMediaType.hls) {
          _cleanupTempFiles(task);
        }
      }

      if (task.status == proto.DownloadStatus.COMPLETED &&
          previousStatus != null &&
          previousStatus != proto.DownloadStatus.COMPLETED) {
        logger.info(
          'Download completed: ${task.title} '
          '(taskId: ${task.taskId}, mediaType: ${task.mediaType})',
        );
        showSimpleToast(
          'download.finished_toast'.i18n.fill({'title': task.title}),
        );
        // The slot's completion drops the task out of `active` between
        // ticks, and without a history refresh the hub shows the finished
        // episode VANISHING — Recent Offline lags behind until some other
        // action refetches page 1. HLS conversions already refresh through
        // the processing path; non-HLS tasks never did.
        unawaited(_refreshHistory());
        // The detail's next entry starts now that this one is done: the
        // backend scheduler holds one running task per detail entry, and
        // completing this task frees that slot for the parked sibling.
        // Note: For completed downloads, the temp files should have been cleaned
        // up by the processing logic (e.g., HLS conversion). We do not clean up
        // here to avoid race conditions, but we rely on the processing logic.
      }

      if (task.status == proto.DownloadStatus.CANCELLED &&
          previousStatus != null &&
          previousStatus != proto.DownloadStatus.CANCELLED) {
        logger.info(
          'Download cancelled: ${task.title} '
          '(taskId: ${task.taskId}, mediaType: ${task.mediaType})',
        );
        _cleanupTempFiles(task);
      }
    }

    final activeIds = tasks.map((t) => t.taskId).toSet();
    _previousStatuses.keys
        .where((id) => !activeIds.contains(id))
        .toList()
        .forEach(_previousStatuses.remove);
  }

  /// Cleans up temporary files associated with a download.
  /// For HLS tasks this removes the whole segment folder in one recursive
  /// delete (the backend keeps every segment of a task in a single dir);
  /// for single-file downloads it removes the file and its emptied parent.
  void _cleanupTempFiles(proto.DownloadProgress download) {
    if (download.mediaType == proto.DownloadMediaType.hls) {
      final dirPath = download.names.isNotEmpty
          ? p.dirname(download.names.first)
          : (download.currentDownloading.isNotEmpty
                ? p.dirname(download.currentDownloading)
                : '');
      if (dirPath.isNotEmpty) {
        DownloadUtils.safeDeletePath(dirPath);
      }
      return;
    }
    // currentDownloading is the single downloaded file for direct/mp4 and
    // torrent tasks; safeDeletePath also prunes the emptied parent dir.
    if (download.currentDownloading.isNotEmpty) {
      DownloadUtils.safeDeletePath(download.currentDownloading);
    }
  }

  /// Merge [incoming] tasks with the current active state, keeping the higher
  /// [DownloadProgress.progress] value when the status hasn't changed. This
  /// prevents the event stream from resetting visible progress to 0 when the
  /// backend re-emits a stale snapshot (e.g. right after app restart).
  Iterable<proto.DownloadProgress> _mergeProgress(
    Iterable<proto.DownloadProgress> incoming,
  ) {
    final currentState = state.value;
    if (currentState == null) return incoming;

    final existingMap = <int, proto.DownloadProgress>{};
    for (final t in currentState.active) {
      existingMap[t.taskId] = t;
    }

    return incoming.map((newTask) {
      final existing = existingMap[newTask.taskId];
      if (existing == null) return newTask;

      if (existing.progress > newTask.progress &&
          existing.status == newTask.status) {
        return proto.DownloadProgress()
          ..mergeFromMessage(newTask)
          ..progress = existing.progress;
      }
      return newTask;
    });
  }

  Future<void> _refreshHistory() async {
    try {
      final currentState = state.value;
      if (currentState == null) return;
      // every page already shown: a refresh must not shrink the list
      final rows = <proto.Download>[];
      var number = 0;
      var more = true;
      while (more && (number == 0 || number < currentState.page)) {
        final page = await fetchHistoryPage(++number);
        rows.addAll(page.downloads);
        more = page.hasMore;
      }
      final latest = state.value;
      if (!ref.mounted || latest == null) return;
      state = AsyncData(
        latest.copyWith(
          history: rows,
          page: number,
          hasMore: more,
          isLoadingMoreHistory: false,
        ),
      );
    } catch (e) {
      logger.severe("Failed to refresh history: $e");
    }
  }

  /// Fetches the next page of download history and appends it.
  ///
  /// Re-entrant calls are ignored while a page is in flight: scroll-end
  /// notifications fire repeatedly, and without the guard every tick would
  /// request the same page and duplicate rows.
  Future<void> loadMoreHistory() async {
    final currentState = state.value;
    if (currentState == null ||
        !currentState.hasMore ||
        currentState.isLoadingMoreHistory) {
      return;
    }

    state = AsyncData(currentState.copyWith(isLoadingMoreHistory: true));
    try {
      final nextPage = currentState.page + 1;
      final page = await fetchHistoryPage(nextPage);

      // Re-read: a stream tick or a delete may have replaced the state while
      // this request was in flight, so `currentState` can be stale.
      final latest = state.value;
      if (latest == null) return;
      state = AsyncData(
        latest.copyWith(
          history: [...latest.history, ...page.downloads],
          page: nextPage,
          hasMore: page.hasMore,
          isLoadingMoreHistory: false,
        ),
      );
    } catch (e) {
      logger.severe("Failed to load more history: $e");
      final latest = state.value;
      if (latest != null) {
        state = AsyncData(latest.copyWith(isLoadingMoreHistory: false));
      }
    }
  }

  /// Removes [download] from the history.
  ///
  /// The backend `DeleteDownload` RPC only drops its database row (plus any
  /// torrent session) — it never touches files on disk. When [deleteFile] is
  /// set, the artifact is removed here first, and the record is kept if that
  /// fails so a file can not be orphaned without an entry pointing at it.
  ///
  /// Returns `true` when the record was removed.
  Future<bool> removeHistoryEntry(
    proto.Download download, {
    required bool deleteFile,
  }) async {
    final removed = await _removeRecord(download, deleteFile: deleteFile);
    if (removed) await _refreshHistory();
    return removed;
  }

  /// Many at once, one list refresh. A file already gone is no failure.
  Future<void> removeHistoryEntries(
    List<proto.Download> rows, {
    required bool deleteFiles,
  }) async {
    for (final row in rows) {
      await _removeRecord(
        row,
        deleteFile: deleteFiles && DownloadUtils.existsOnDisk(row.savePath),
      );
    }
    await _refreshHistory();
  }

  Future<bool> _removeRecord(
    proto.Download download, {
    required bool deleteFile,
  }) async {
    if (deleteFile) {
      final removed = await DownloadUtils.deleteSavedFile(download.savePath);
      if (!removed) {
        showSimpleToast(
          'download.delete_file_failed'.i18n.fill({'title': download.title}),
        );
        return false;
      }
    }

    try {
      await MiruGrpcClient.downloadClient.deleteDownload(
        proto.DeleteDownloadRequest()..id = download.id,
      );
    } catch (e) {
      logger.severe('Failed to delete download record ${download.id}: $e');
      showSimpleToast(
        'download.delete_record_failed'.i18n.fill({'title': download.title}),
      );
      return false;
    }
    return true;
  }

  Future<List<proto.Download>> getDownloadsByPackageAndDetailUrl(
    String package,
    String detailUrl,
  ) async {
    try {
      final res = await MiruGrpcClient.downloadClient
          .getDownloadsByPackageAndDetailUrl(
            proto.GetDownloadsByPackageAndDetailUrlRequest()
              ..package = package
              ..detailUrl = detailUrl,
          );
      return res.downloads;
    } catch (e) {
      logger.severe("Failed to get downloads by package and detail url: $e");
      return [];
    }
  }

  Future<void> _processDownload(proto.DownloadProgress download) async {
    final key = download.key;
    // Reserve synchronously: the stream keeps emitting CONVERTING ticks
    // until the frontend's terminal update lands, and every await below
    // (segment discovery, validation) is a window where a second tick
    // could otherwise pass the contains-check and start a duplicate merge
    // that races the first one's folder cleanup. The catch block releases
    // the reservation so a failed attempt can still be retried.
    if (!_processedTasks.add(key)) return;

    try {
      final downloadPath = MiruSettings.getSettingSync<String>(
        SettingKey.downloadPath,
      );
      if (downloadPath.isEmpty) {
        logger.warning(
          "Download path not set, skipping processing for ${download.title}",
        );
        // Release the reservation so the task is retried once the user
        // configures a download path.
        _processedTasks.remove(key);
        return;
      }

      // Only HLS downloads need FFmpeg conversion on the frontend
      final isHls = download.mediaType == proto.DownloadMediaType.hls;

      // If names is empty but this is an HLS task, try to rebuild the
      // segment list from the segment directory on disk.  After a backend
      // restart, the Names field is not persisted in the DB, so the
      // frontend receives an empty list.  The segments are still in the
      // savePath directory and can be discovered by scanning for files
      // whose base name is a number (e.g. 0.ts, 1.ts).
      List<String> segments = download.names;
      if (isHls && segments.isEmpty && download.currentDownloading.isNotEmpty) {
        segments = await discoverHlsSegments(download.currentDownloading);
        if (segments.isEmpty) {
          logger.warning(
            "HLS conversion: no segment files found in "
            '${download.currentDownloading}',
          );
        }
      }

      // Guard against converting an incomplete or damaged segment list: a
      // short but self-consistent list would "succeed" and mark a truncated
      // video COMPLETED. The catch below downloads the gaps again.
      if (isHls) {
        await DownloadUtils.requireReadableSegments(segments, download.total);
      }

      await DownloadUtils.processFinishedDownload(
        taskId: download.taskId.toString(),
        segments: segments,
        currentPath: download.currentDownloading,
        targetDir: downloadPath,
        isHls: isHls,
        title: download.title,
        category: download.category,
        package: download.package,
        epKey: download.key,
      );

      _segmentRepairs.remove(key);
      showSimpleToast(
        'download.finished_toast'.i18n.fill({'title': download.title}),
      );

      await _refreshHistory();
    } catch (e) {
      if (e is BrokenSegmentsException && await _repairSegments(download, e)) {
        return;
      }
      _segmentRepairs.remove(key);
      logger.severe("Failed to process download: $e");
      // Surface a user-visible error toast so a failed FFmpeg conversion is
      // not silent (previously the process crashed before this point).
      showSimpleToast(
        'download.convert_failed'.i18n.fill({'title': download.title}),
      );
      // Report the failure (with reason) to the backend so the task moves
      // to FAILED instead of being stuck in CONVERTING forever. Propagate
      // reporting errors to the log — if this gRPC call fails the backend
      // stays CONVERTING and the next stream tick will retry the whole
      // flow, which is the intended recovery path.
      try {
        await DownloadUtils.updateStatusOrThrow(
          taskId: download.taskId.toString(),
          status: proto.DownloadStatus.FAILED,
          error: '$e',
        );
      } catch (reportError) {
        logger.severe(
          "Failed to report FAILED for task ${download.taskId}: $reportError",
        );
      }
      _optimisticallyUpdateStatus(download.taskId, proto.DownloadStatus.FAILED);
      // Remove from _processedTasks so the user can retry by hitting Resume.
      _processedTasks.remove(key);
    }
  }

  /// How often one download may go back for damaged segments. A segment that
  /// is still broken after that is broken at the source.
  static const int _maxSegmentRepairs = 2;

  /// Sends a task with missing or damaged segments back to the backend, which
  /// downloads only those and returns to CONVERTING. False when the task has
  /// to fail instead.
  Future<bool> _repairSegments(
    proto.DownloadProgress download,
    BrokenSegmentsException problem,
  ) async {
    final attempt = (_segmentRepairs[download.key] ?? 0) + 1;
    if (attempt > _maxSegmentRepairs) return false;
    if (await downloadNetworkBlocked()) return false;
    _segmentRepairs[download.key] = attempt;
    logger.warning(
      'Repairing "${download.title}" (attempt $attempt): $problem',
    );
    try {
      await MiruGrpcClient.downloadClient.resumeDownload(
        proto.ResumeDownloadRequest()..taskId = download.taskId,
      );
    } catch (e) {
      logger.severe('Failed to resume ${download.taskId} for repair: $e');
      return false;
    }
    _processedTasks.remove(download.key);
    if (!ref.mounted) return true;
    _optimisticallyUpdateStatus(
      download.taskId,
      proto.DownloadStatus.DOWNLOADING,
    );
    return true;
  }

  /// The pure helpers live in `download_provider_helpers.dart`; these
  /// forwarders keep the call sites (and the tests) reading the same.
  static List<proto.DownloadProgress> filterActive(
    Iterable<proto.DownloadProgress> tasks,
  ) => helpers.filterActive(tasks);

  static List<int> globalOrderAfterReorder({
    required List<proto.DownloadProgress> full,
    required List<proto.DownloadProgress> filtered,
    required int oldIndex,
    required int newIndex,
  }) => helpers.globalOrderAfterReorder(
    full: full,
    filtered: filtered,
    oldIndex: oldIndex,
    newIndex: newIndex,
  );

  /// The same splice for a list whose new order is already known (the full
  /// queue's drag hands over the reordered batch ids, and the host flattens
  /// them to tasks before calling this).
  static List<int> globalOrderFromFiltered({
    required List<proto.DownloadProgress> full,
    required List<proto.DownloadProgress> filtered,
  }) => helpers.globalOrderFromFiltered(full: full, filtered: filtered);

  /// The BACKEND priority order for a start: the promoted batch first, then
  /// the occupant it displaced, then the rest. The backend's scheduler
  /// promotes the highest-priority QUEUED task into a free slot, so the
  /// batch the user picked MUST lead this list.
  static List<int> backendOrderAfterStart({
    required List<proto.DownloadProgress> full,
    required Iterable<int> promotedIds,
    Iterable<int> displacedIds = const [],
  }) => helpers.backendOrderAfterStart(
    full: full,
    promotedIds: promotedIds,
    displacedIds: displacedIds,
  );

  static Future<bool> downloadFileExists(String? savePath) =>
      helpers.downloadFileExists(savePath);

  static Future<bool> downloadFileHasContent(String? savePath) =>
      helpers.downloadFileHasContent(savePath);

  static Future<List<String>> discoverHlsSegments(String dirPath) =>
      helpers.discoverHlsSegments(dirPath);

  /// Mark an episode key as "preparing" (fetching watch URL before download).
  void startPreparing(String key) {
    state.whenData((currentState) {
      state = AsyncData(
        currentState.copyWith(
          preparingKeys: {...currentState.preparingKeys, key},
        ),
      );
    });
  }

  /// Mark an episode key as no longer preparing.
  void finishPreparing(String key) {
    state.whenData((currentState) {
      final updated = {...currentState.preparingKeys}..remove(key);
      state = AsyncData(currentState.copyWith(preparingKeys: updated));
    });
  }

  /// Returns the configured max concurrent download count (read from settings,
  /// which mirrors what the backend scheduler uses).
  int get maxConcurrent {
    // Clamped for display: a cap stored by an older build can sit above
    // the supported range, and every surface reading it (the hub's slot
    // count, the preference sheet) speaks the supported range only.
    return MiruSettings.getSettingSync<int>(SettingKey.downloadConcurrent)
        .clamp(kMinDownloadSlots, kMaxDownloadSlots);
  }

  /// Persists and pushes the max concurrent download count to the backend so
  /// the scheduler cap updates immediately.
  Future<void> setMaxConcurrent(int value) async {
    final n = value.clamp(kMinDownloadSlots, kMaxDownloadSlots);
    MiruSettings.setSettingSync(SettingKey.downloadConcurrent, n.toString());
    await _replanConcurrency();
  }

  /// Re-asserts the frontend's scheduling intent against the core: push
  /// the cap, stop what it cannot hold, and start what it leaves room
  /// for. The frontend is the brain and the backend only executes, so
  /// every connect and every cap change re-plans the queue from here —
  /// otherwise a cap re-stated over a held queue (or a queue restored
  /// after a restart) sits with free slots and nothing running.
  Future<void> _replanConcurrency() async {
    final cap = maxConcurrent;
    await _pushConcurrencyCap();
    // Shrink only. Growing is the backend's job: `SetMaxConcurrent` demotes
    // the excess to QUEUED and its scheduler promotes QUEUED work into the
    // freed slots. A PAUSED task is the USER's pause and is never resumed
    // by a cap change -- the old `_fillFreeSlots(cap)` here resumed every
    // paused download the moment the cap left room for it.
    await _pauseBeyondCap(cap);
  }

  /// Stops the transfers the new cap has no room for, from HERE.
  ///
  /// The backend scheduler only re-plans on its own lifecycle transitions,
  /// so a cap change landing between two ticks leaves the extra transfers
  /// running until one of them finishes — the user watches the number they
  /// just set being ignored. Reading the live status and pausing the running
  /// tasks beyond the cap (lowest priority first, the same victim order the
  /// backend's own demotion picks) makes the setting bite at once, and the
  /// optimistic status write repaints the hub before the next stream tick.
  Future<void> _pauseBeyondCap(int cap) async {
    if (!ref.mounted) return;
    Iterable<proto.DownloadProgress> live;
    try {
      final statusRes = await MiruGrpcClient.downloadClient.getDownloadStatus(
        proto.GetDownloadStatusRequest(),
      );
      if (!ref.mounted) return;
      live = statusRes.downloadStatus.values;
    } catch (e) {
      logger.warning('reading download status for the cap change failed: $e');
      live = state.value?.active ?? const [];
    }
    final excess = runningTasksBeyondCap(live, cap);
    for (final task in excess) {
      try {
        await MiruGrpcClient.downloadClient.pauseDownload(
          proto.PauseDownloadRequest()..taskId = task.taskId,
        );
        _optimisticallyUpdateStatus(task.taskId, proto.DownloadStatus.PAUSED);
      } catch (e) {
        logger.warning('pause beyond cap failed for task ${task.taskId}: $e');
      }
    }
    if (excess.isNotEmpty) {
      _scheduleConfirmRefreshes();
    }
  }

  /// Resumes held (Paused) entries into free slots, in the active list's
  /// priority order. Only the network hold's release calls it, always with
  /// [onlyTaskIds] -- a cap change must NOT resume what the user paused.
  ///
  /// Entries are counted the way the
  /// backend counts them (one running task per detail entry, capped
  /// globally), and a held entry whose entry already runs is skipped so
  /// the backend's own per-entry rule is never violated.
  ///
  /// [onlyTaskIds] narrows the fill to the given tasks — the network
  /// hold's release uses it so it resumes what the hold stopped and not
  /// the whole paused queue (a general fill at startup started a queue
  /// the user had left waiting).
  Future<void> _fillFreeSlots(int cap, {Set<int>? onlyTaskIds}) async {
    if (!ref.mounted) return;
    Iterable<proto.DownloadProgress> live;
    try {
      final statusRes = await MiruGrpcClient.downloadClient.getDownloadStatus(
        proto.GetDownloadStatusRequest(),
      );
      if (!ref.mounted) return;
      live = statusRes.downloadStatus.values;
    } catch (e) {
      logger.warning('reading download status for the slot fill failed: $e');
      live = state.value?.active ?? const [];
    }
    final busyEntries = <String>{};
    for (final task in live) {
      if (task.status == proto.DownloadStatus.DOWNLOADING ||
          task.status == proto.DownloadStatus.CONVERTING) {
        busyEntries.add(detailEntryKeyOf(task));
      }
    }
    var free = cap - busyEntries.length;
    final held = [
      for (final task in live)
        if (task.status == proto.DownloadStatus.PAUSED ||
            // A task the network hold parked: the backend may still report
            // it as running for a tick after the pause, but the hold KNOWS
            // it stopped it — so it is the one entry this release resumes.
            (onlyTaskIds?.contains(task.taskId) ?? false))
          task,
    ];
    if (free <= 0) return;
    for (final task in held) {
      if (free <= 0) return;
      if (busyEntries.contains(detailEntryKeyOf(task))) continue;
      try {
        await MiruGrpcClient.downloadClient.resumeDownload(
          proto.ResumeDownloadRequest()..taskId = task.taskId,
        );
        busyEntries.add(detailEntryKeyOf(task));
        free -= 1;
        _optimisticallyUpdateStatus(
          task.taskId,
          proto.DownloadStatus.DOWNLOADING,
        );
      } catch (e) {
        logger.warning('resume into a free slot failed for ${task.taskId}: $e');
      }
    }
    _scheduleConfirmRefreshes();
  }

  /// Pushes the stored concurrency setting to the backend WITHOUT writing
  /// the setting again — used by the slider and by connect-time reconcile.
  Future<void> _pushConcurrencyCap() async {
    try {
      await MiruGrpcClient.downloadClient.setDownloadConcurrent(
        proto.SetDownloadConcurrentRequest()
          ..maxConcurrent = maxConcurrent.clamp(
            kMinDownloadSlots,
            kMaxDownloadSlots,
          ),
      );
    } catch (e) {
      logger.severe('Failed to set max concurrent downloads: $e');
    }
  }

  /// Sends a new desired order for the active tasks to the backend, which
  /// reassigns priorities (front = highest) and re-runs the scheduler.
  ///
  /// The local list is re-ordered HERE, in the same call: without it the
  /// visible list kept the old order until the next stream tick, so the row
  /// the user dropped snapped straight back to where it came from (and a
  /// tick landing mid-drag cancelled the gesture outright).
  Future<void> reorderActive(List<int> orderedTaskIds) async {
    // Preserve locally so the next stream tick maintains this order.
    _userOrderedTaskIds = orderedTaskIds;
    _optimisticallyReorder(orderedTaskIds);
    try {
      await MiruGrpcClient.downloadClient.reorderDownloads(
        proto.ReorderDownloadsRequest()..orderedTaskIds.addAll(orderedTaskIds),
      );
    } catch (e) {
      logger.severe('Failed to reorder downloads: $e');
    }
  }

  /// Re-orders the local active list by [orderedTaskIds] (front = first),
  /// appending anything the order does not name.
  void _optimisticallyReorder(List<int> orderedTaskIds) {
    state.whenData((currentState) {
      if (currentState.active.isEmpty) return;
      final rank = {for (final (i, id) in orderedTaskIds.indexed) id: i};
      final sorted = [...currentState.active]
        ..sort((a, b) {
          final ra = rank[a.taskId] ?? orderedTaskIds.length;
          final rb = rank[b.taskId] ?? orderedTaskIds.length;
          return ra == rb ? a.taskId.compareTo(b.taskId) : ra.compareTo(rb);
        });
      state = AsyncData(currentState.copyWith(active: sorted));
    });
  }

  /// Sets the priority of a single active task and re-runs the scheduler.
  Future<void> setDownloadPriority(int taskId, int priority) async {
    try {
      await MiruGrpcClient.downloadClient.setDownloadPriority(
        proto.SetDownloadPriorityRequest()
          ..taskId = taskId
          ..priority = priority,
      );
    } catch (e) {
      logger.severe('Failed to set download priority: $e');
    }
  }

  Future<void> sendAction(
    BuildContext context,
    String id,
    proto.DownloadAction action,
  ) async {
    final taskId = int.tryParse(id);
    if (taskId == null) return;

    try {
      switch (action) {
        case proto.DownloadAction.PAUSE:
          await MiruGrpcClient.downloadClient.pauseDownload(
            proto.PauseDownloadRequest()..taskId = taskId,
          );
          _optimisticallyUpdateStatus(taskId, proto.DownloadStatus.PAUSED);
        case proto.DownloadAction.RESUME:
          await MiruGrpcClient.downloadClient.resumeDownload(
            proto.ResumeDownloadRequest()..taskId = taskId,
          );
          // Clear processed-tasks entry so a failed Converting task can be
          // retried (e.g. when user resumes after FFmpeg failure).
          final task = state.value?.active.where((t) => t.taskId == taskId);
          if (task != null && task.isNotEmpty) {
            _processedTasks.remove(task.first.key);
          }
          _optimisticallyUpdateStatus(taskId, proto.DownloadStatus.DOWNLOADING);
          // Refresh from backend after short delay to confirm real state.
          _scheduleConfirmRefreshes();
        case proto.DownloadAction.CANCEL:
          // Capture the task before the backend drops it, so we can clean up
          // its temporary files even if the status-transition stream never
          // delivers a terminal event for it.
          final task = state.value?.active.where((t) => t.taskId == taskId);
          await MiruGrpcClient.downloadClient.cancelDownload(
            proto.CancelDownloadRequest()..taskId = taskId,
          );
          if (task != null && task.isNotEmpty) {
            _cleanupTempFiles(task.first);
          }
          state.whenData((currentState) {
            state = AsyncData(
              currentState.copyWith(
                active: currentState.active
                    .where((t) => t.taskId != taskId)
                    .toList(),
              ),
            );
          });
      }
    } catch (e) {
      if (!context.mounted) return;
      // The toast carries the core's OWN headline, not the exception text:
      // a gRPC error carries a Go stack as status details, and printing it
      // whole overflowed the toaster's row by a thousand pixels. The full
      // report goes to the log where it belongs.
      final headline = GrpcFailure.from(e).headline;
      logger.severe('Failed to ${action.name} download $taskId: $e');
      showSimpleToast(
        'download.action_failed'.i18n.fill({
          'action': action.name,
          'reason': headline,
        }),
      );
    }
  }

  /// Batches removed through the new downloads screens, keyed by the
  /// `package|series` id the adapter groups them under, so an undo can
  /// re-queue with the exact request they were started with.
  final Map<String, List<proto.DownloadProgress>> _removedBatches = {};

  /// Finished rows removed from a series screen, keyed by row id.
  final Map<String, proto.Download> _removedRows = {};

  void stashRemovedBatch(String batchId, List<proto.DownloadProgress> tasks) =>
      _removedBatches[batchId] = tasks;

  void stashRemovedRow(proto.Download row) => _removedRows['${row.id}'] = row;

  /// Re-queues a batch stashed before its cancel; no-op when nothing is
  /// stashed under [batchId].
  Future<void> restoreRemovedBatch(String batchId) async {
    final tasks = _removedBatches.remove(batchId);
    if (tasks == null || tasks.isEmpty) return;
    // The task row carries its own detail url now; the history lookup is
    // only the fallback for rows queued before the field reached the wire.
    final detailUrl = tasks.first.detailUrl.isNotEmpty
        ? tasks.first.detailUrl
        : detailUrlForSeries(
            state.value?.history ?? const [],
            tasks.first.package,
            seriesTitleOf(
              tasks.first.title,
              package: tasks.first.package,
              key: tasks.first.key,
            ),
          );
    for (final task in tasks) {
      await _requeueTask(task, detailUrl);
    }
  }

  /// Re-queues a finished row stashed before its delete; no-op when nothing
  /// is stashed under the row's id.
  Future<void> restoreRemovedRow(String rowId) async {
    final row = _removedRows.remove(rowId);
    if (row == null) return;
    final url = row.url.isNotEmpty ? row.url.first : row.downloadUrl;
    await requeueDownload(
      url: url,
      package: row.package,
      detailUrl: row.detailUrl,
      key: row.key,
      title: row.title,
      mediaType: row.mediaType,
      category: row.category,
    );
  }

  /// Retry a FAILED task by starting a FRESH task.
  ///
  /// `ResumeDownload` is the wrong tool here. The backend's `ResumeTask`
  /// re-queues the task with the URL it already has, and a task that failed
  /// because its link EXPIRED will fail again with the same dead link. A
  /// fresh `Download` request is what re-resolves the source, so an expired
  /// link can actually recover.
  ///
  /// The old task is cancelled first so the failed row does not sit in the
  /// queue next to its own replacement.
  Future<void> retryFailedTask(proto.DownloadProgress task) async {
    if (task.status != proto.DownloadStatus.FAILED) return;
    if (task.mediaType == proto.DownloadMediaType.hls) {
      // The backend reads the playlist again after a failure and keeps the
      // segments that are fine, so a resume beats starting over.
      if (await downloadNetworkBlocked()) return;
      try {
        await MiruGrpcClient.downloadClient.resumeDownload(
          proto.ResumeDownloadRequest()..taskId = task.taskId,
        );
        _processedTasks.remove(task.key);
        _optimisticallyUpdateStatus(
          task.taskId,
          proto.DownloadStatus.DOWNLOADING,
        );
        return;
      } catch (e) {
        logger.warning('Resume of ${task.taskId} failed, starting over: $e');
      }
    }
    // The progress row carries its detail url; the history lookup is only
    // the fallback for rows queued before the field reached the wire.
    final detailUrl = task.detailUrl.isNotEmpty
        ? task.detailUrl
        : detailUrlForSeries(
            state.value?.history ?? const [],
            task.package,
            seriesTitleOf(task.title, package: task.package, key: task.key),
          );
    // Cancel the dead task so the queue does not show both it and its
    // replacement. The cancel is done directly rather than through
    // `sendAction`, which needs a BuildContext for its error toast.
    try {
      await MiruGrpcClient.downloadClient.cancelDownload(
        proto.CancelDownloadRequest()..taskId = task.taskId,
      );
      _cleanupTempFiles(task);
    } catch (e) {
      logger.warning('Failed to cancel the failed task ${task.taskId}: $e');
    }
    await _requeueTask(task, detailUrl);
  }

  Future<void> _requeueTask(
    proto.DownloadProgress task,
    String detailUrl,
  ) async {
    await requeueDownload(
      url: task.url,
      package: task.package,
      detailUrl: detailUrl,
      key: task.key,
      title: task.title,
      mediaType: task.mediaType,
      category: task.category,
    );
  }

  /// Re-queues a download with the same request it was cancelled with, so an
  /// "undo remove" on the new downloads screens really restores the work.
  ///
  /// The request itself lives in the re-queue service; this wrapper keeps the
  /// provider's public surface and refreshes the live list afterwards.
  Future<void> requeueDownload({
    required String url,
    required String package,
    required String detailUrl,
    required String key,
    required String title,
    required proto.DownloadMediaType mediaType,
    required proto.DownloadCategory category,
  }) async {
    final outcome = await requeue.requeueDownload(
      url: url,
      package: package,
      detailUrl: detailUrl,
      key: key,
      title: title,
      mediaType: mediaType,
      category: category,
    );
    if (outcome == RequeueOutcome.queued) {
      await refreshActiveStatus();
    }
  }

  /// Immediately update a task's status in local state so the UI reflects the
  /// action without waiting for the next backend event tick.
  void _optimisticallyUpdateStatus(int taskId, proto.DownloadStatus newStatus) {
    state.whenData((currentState) {
      final updatedActive = currentState.active.map((task) {
        if (task.taskId == taskId) {
          // Create a copy to avoid mutating the original protobuf message,
          // which could corrupt shared references held by the event stream.
          return proto.DownloadProgress()
            ..mergeFromMessage(task)
            ..status = newStatus;
        }
        return task;
      }).toList();
      state = AsyncData(currentState.copyWith(active: updatedActive));
    });
  }

  /// Re-fetch active download status from the backend. Used after resume to
  /// pick up the real state the backend settled on (handles cases where the
  /// event stream is delayed or the backend re-queued the task).
  /// Schedules the 1s/3s backend confirm reads that follow a state-changing
  /// action, tracking each timer so dispose can cancel it.
  void _scheduleConfirmRefreshes() {
    for (final delay in const [Duration(seconds: 1), Duration(seconds: 3)]) {
      _confirmRefreshTimers.add(Timer(delay, refreshActiveStatus));
    }
  }

  void _cancelConfirmRefreshes() {
    for (final timer in _confirmRefreshTimers) {
      timer.cancel();
    }
    _confirmRefreshTimers.clear();
  }

  Future<void> refreshActiveStatus() async {
    try {
      final statusRes = await MiruGrpcClient.downloadClient.getDownloadStatus(
        proto.GetDownloadStatusRequest(),
      );
      final allTasks = statusRes.downloadStatus.values;
      // The refresh can outlive the provider (the 1s/3s confirm reads
      // after an action, a container tear-down mid-flight) — never touch
      // state on a dead ref.
      if (!ref.mounted) return;
      // Merge so the poll never regresses progress either.
      final merged = _mergeProgress(allTasks);
      final sortedActive = _sortActiveByOrder(merged);
      state.whenData((currentState) {
        state = AsyncData(currentState.copyWith(active: sortedActive));
      });

      // Detect status transitions from poll as well, so
      // failure/completion toasts fire even when the event stream misses ticks.
      _handleStatusTransitions(merged);
      // Storage footprint may have changed (temp -> completed file).
      refreshStorageStats();
    } catch (e) {
      // Silently ignore — the event stream will eventually catch up.
    }
  }
}
