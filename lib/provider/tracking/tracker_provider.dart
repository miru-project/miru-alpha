import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:miru_alpha/data/services/trackers/anilist_tracker.dart';
import 'package:miru_alpha/data/services/trackers/tmdb_tracker.dart';
import 'package:miru_alpha/data/services/trackers/tracker.dart';
import 'package:miru_alpha/domain/models/tracking.dart';
import 'package:miru_alpha/provider/backend_connection_provider.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:url_launcher/url_launcher.dart';

part 'tracker_provider.g.dart';

/// Every tracking service, in tab order. Add new ones here.
@Riverpod(keepAlive: true)
List<Tracker> trackers(Ref ref) => const [AnilistTracker(), TmdbTracker()];

/// Opens a page in the browser; a seam for tests.
@Riverpod(keepAlive: true)
Future<bool> Function(Uri) trackingBrowser(Ref ref) =>
    (url) => launchUrl(url, mode: LaunchMode.externalApplication);

/// The user signed in to one tracker; null = signed out, an error = couldn't
/// ask.
@riverpod
class TrackerAccount extends _$TrackerAccount {
  Tracker get _tracker =>
      ref.read(trackersProvider).firstWhere((t) => t.id == trackerId);

  @override
  Future<DomainTrackingAccount?> build(String trackerId) async {
    // Logins and API keys are only known once the core is up.
    await ref.watch(backendConnectionProvider.future);
    return _tracker.account(ref);
  }

  /// Asks again; false while there is nobody. Throws when it couldn't ask.
  Future<bool> reload() async {
    _tracker.forgetAccount(ref);
    ref.invalidateSelf();
    return await future != null;
  }

  Future<void> logout() async {
    await _tracker.logout(ref);
    if (ref.mounted) state = const AsyncData(null);
  }
}

/// The user's lists for one kind of title; empty while signed out.
@riverpod
class TrackerLibrary extends _$TrackerLibrary {
  Tracker get _tracker =>
      ref.read(trackersProvider).firstWhere((t) => t.id == trackerId);

  @override
  Future<TrackingLists> build(String trackerId, TrackingMedia media) async {
    final account = await ref.watch(trackerAccountProvider(trackerId).future);
    return account == null
        ? const {}
        : await _tracker.lists(ref, account, media);
  }

  /// Asks again; what is shown stays until the answer.
  Future<void> reload() async {
    _tracker.forgetLists(ref, media);
    ref.invalidateSelf();
    try {
      await future;
    } catch (_) {
      // Shown by the page.
    }
  }

  /// Puts [entry] on [list] or takes it off. Changes the lists at once and
  /// undoes that if the tracker refuses; false then.
  Future<bool> setOnList(
    DomainTrackingEntry entry,
    TrackingList list, {
    required bool on,
  }) async {
    final account = ref.read(trackerAccountProvider(trackerId)).value;
    if (account == null || state.value == null) return false;
    void apply(bool on, [int at = 0]) {
      final lists = state.value;
      if (lists == null) return;
      final items = [
        for (final e in lists[list] ?? const <DomainTrackingEntry>[])
          if (e.mediaId != entry.mediaId) e,
      ];
      if (on) items.insert(at.clamp(0, items.length), entry);
      state = AsyncData({...lists, list: items});
    }

    final before = (state.value![list] ?? const []).indexWhere(
      (e) => e.mediaId == entry.mediaId,
    );
    final link = ref.keepAlive();
    apply(on);
    try {
      await _tracker.setOnList(account, entry, list, on: on);
      return true;
    } catch (_) {
      if (ref.mounted) apply(before >= 0, before);
      return false;
    } finally {
      link.close();
    }
  }
}

/// Id of the tracker whose sign-in waits for approval in the browser, if any.
/// The browser ends at the core, which can't call back: ask for the account
/// until it is there.
@Riverpod(keepAlive: true)
class TrackingLogin extends _$TrackingLogin {
  static const interval = Duration(seconds: 3);
  static const window = Duration(minutes: 10);

  Timer? _timer;
  int _attempt = 0;

  /// Keeps the account alive if the page is left meanwhile.
  ProviderSubscription<Object?>? _account;

  @override
  String? build() {
    ref.onDispose(() => _timer?.cancel());
    return null;
  }

  Future<void> start(Tracker tracker) async {
    cancel();
    final attempt = _attempt;
    state = tracker.id;
    _account = ref.listen(trackerAccountProvider(tracker.id), (_, _) {});
    try {
      final page = await tracker.loginPage();
      if (attempt != _attempt) return;
      if (!await ref.read(trackingBrowserProvider)(page)) {
        throw StateError('no browser');
      }
      if (attempt == _attempt) _poll(tracker, DateTime.now().add(window));
    } catch (e) {
      // The type only: a request error may print its key.
      logger.warning('${tracker.name} sign-in failed: ${e.runtimeType}');
      if (attempt != _attempt) return;
      cancel();
      showSimpleToast(
        'tracking.login_failed'.i18n.fill({'provider': tracker.name}),
        3,
      );
    }
  }

  void cancel() {
    _attempt++;
    _timer?.cancel();
    _account?.close();
    _account = null;
    state = null;
  }

  void _poll(Tracker tracker, DateTime deadline) {
    final attempt = _attempt;
    _timer = Timer(interval, () async {
      var connected = false;
      try {
        connected = await ref
            .read(trackerAccountProvider(tracker.id).notifier)
            .reload();
      } catch (e) {
        logger.info('${tracker.name} sign-in check: ${e.runtimeType}');
      }
      if (attempt != _attempt) return;
      if (connected || DateTime.now().isAfter(deadline)) return cancel();
      _poll(tracker, deadline);
    });
  }
}
