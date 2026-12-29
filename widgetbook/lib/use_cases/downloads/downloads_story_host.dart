import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/provider/download/download_sizes_provider.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/ui/features/download/views/mobile_downloads_hub.dart';
import 'package:miru_alpha/ui/features/download/views/full_queue_view.dart';
import 'package:miru_alpha/ui/features/download/views/mobile_full_queue.dart';
import 'package:miru_alpha/ui/features/download/views/mobile_offline_library.dart';
import 'package:miru_alpha/ui/features/download/views/offline_series_host.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

import 'downloads_proto_fixtures.dart';
import '../use_case_harness.dart';

/// The catalog mounts the app's REAL downloads screens.
///
/// These are the shipping screen classes — `MobileDownloadsHub`,
/// `MobileFullQueue`, `MobileOfflineLibrary`, `OfflineSeriesHost` — the
/// very ones the router mounts at `/home/download`, `/home/download/queue`,
/// `/home/download/library` and `/home/download/library/series`.
///
/// Only the DATA is faked: the download provider and the size provider are
/// overridden with fixture state, and every backend call the notifier would
/// make is stubbed. Everything else — the screen's own build method, the
/// adapters that turn the backend's proto rows into view models, the
/// callbacks that drive the provider — is the app's own code, so the story
/// cannot drift away from what ships.
///
/// The earlier stories mounted the view widgets directly with hand-built
/// model objects. That skipped the whole layer above the view: the screens'
/// providers, the adapters and the navigation were never exercised, so a
/// story could look right while the shipping screen did something else.

/// The download notifier the catalog stories use.
///
/// It returns the fixture state and stubs every call that would reach the
/// backend, so the app's REAL screens run their own wiring — the providers,
/// the adapters, the callbacks — without a live gRPC connection.
///
/// It is deliberately the real notifier with its `build()` replaced, not a
/// hand-written stand-in: a stand-in would drift from the shipping class's
/// method signatures, and the drift only shows up when the app changes.
class FakeDownloadNotifier extends DownloadNotifier {
  FakeDownloadNotifier(this.fixture);

  final DownloadState fixture;

  @override
  AsyncValue<DownloadState> build() => AsyncData(fixture);

  // The backend calls below have no meaning in a story. They are overridden
  // rather than left to the real implementation so no story can reach the
  // network.

  @override
  Future<void> sendAction(
    BuildContext context,
    String id,
    proto.DownloadAction action,
  ) async {}

  @override
  Future<void> reorderActive(List<int> orderedTaskIds) async {}

  @override
  Future<List<proto.Download>> getDownloadsByPackageAndDetailUrl(
    String package,
    String detailUrl,
  ) async {
    return seriesRowsFixture(package: package, detailUrl: detailUrl);
  }

  @override
  Future<bool> removeHistoryEntry(
    proto.Download download, {
    required bool deleteFile,
  }) async => true;

  @override
  Future<void> removeHistoryEntries(
    List<proto.Download> rows, {
    required bool deleteFiles,
  }) async {}

  @override
  Future<void> retryFailedTask(proto.DownloadProgress task) async {}

  @override
  Future<void> requeueDownload({
    required String url,
    required String package,
    required String detailUrl,
    required String key,
    required String title,
    required proto.DownloadMediaType mediaType,
    required proto.DownloadCategory category,
  }) async {}

  @override
  Future<void> refreshActiveStatus() async {}

  @override
  void setDragging(bool dragging) {}

  @override
  void startPreparing(String key) {}

  @override
  void finishPreparing(String key) {}
}

/// The sizes notifier the catalog stories use.
///
/// The real one stats the saved files on disk, which a story has none of, so
/// the fixture supplies the numbers.
class FakeDownloadSizesNotifier extends DownloadSizesNotifier {
  FakeDownloadSizesNotifier(this.fixture);

  final DownloadSizeIndex fixture;

  @override
  Future<DownloadSizeIndex> build() async => fixture;
}

/// The host for the real downloads screens.
///
/// The screens navigate with `context.push(...)`, so the story needs a
/// router. It is a real [GoRouter] with the app's own route PATHS for the
/// downloads area, so a tap on "View queue" in a story lands on the real
/// queue screen — the story is a working app slice, not a screenshot.
class DownloadsHost extends StatelessWidget {
  const DownloadsHost({
    super.key,
    required this.child,
    this.state = downloadStateFixture,
    this.sizes = downloadSizesFixture,
  });

  final Widget child;

  /// The download state the host's provider scope serves.
  final DownloadState Function() state;

  /// The on-disk sizes the host's provider scope serves.
  final DownloadSizeIndex Function() sizes;

  @override
  Widget build(BuildContext context) {
    return _DownloadsRouterScope(state: state, sizes: sizes, child: child);
  }
}

/// Holds the router and the provider scope for the downloads stories.
class _DownloadsRouterScope extends StatefulWidget {
  const _DownloadsRouterScope({
    required this.child,
    this.state = downloadStateFixture,
    this.sizes = downloadSizesFixture,
  });

  final Widget child;

  /// The download state the stories run on.
  ///
  /// It is a FACTORY, not a value, so each story gets its own state and the
  /// empty-state story can swap in a state with nothing in it.
  final DownloadState Function() state;

  /// The on-disk sizes, as a factory for the same reason.
  final DownloadSizeIndex Function() sizes;

  @override
  State<_DownloadsRouterScope> createState() => _DownloadsRouterScopeState();
}

class _DownloadsRouterScopeState extends State<_DownloadsRouterScope> {
  late final GoRouter _router = _buildRouter();
  late final ProviderContainer _container = ProviderContainer(
    // Only the DATA is overridden. The screens, their providers and their
    // adapters are the app's own.
    overrides: [
      downloadProvider.overrideWith(() => FakeDownloadNotifier(widget.state())),
      downloadSizesProvider.overrideWith(
        () => FakeDownloadSizesNotifier(widget.sizes()),
      ),
    ],
  );

  @override
  void dispose() {
    _container.dispose();
    _router.dispose();
    super.dispose();
  }

  GoRouter _buildRouter() {
    return GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (context, state) => widget.child),
        // The app's own paths for the downloads area, so the navigation
        // callbacks in the real screens resolve exactly as they do in the
        // app.
        GoRoute(
          path: '/home/download/queue',
          builder: (context, state) => MobileFullQueue(
            // The app's route reads the same parameter, so the hub's
            // attention banner deep-links to the failed downloads here
            // exactly as it does in the app.
            initialTab: state.uri.queryParameters['tab'] == 'attention'
                ? QueueTab.attention
                : QueueTab.all,
          ),
        ),
        GoRoute(
          path: '/home/download/library',
          builder: (context, state) => const MobileOfflineLibrary(),
        ),
        GoRoute(
          path: '/home/download/library/series',
          builder: (context, state) => OfflineSeriesHost(
            package: state.uri.queryParameters['package'] ?? '',
            detailUrl: state.uri.queryParameters['detailUrl'] ?? '',
            title: state.uri.queryParameters['title'] ?? '',
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return UncontrolledProviderScope(
      container: _container,
      child: Builder(
        builder: (context) => MaterialApp.router(
          routerConfig: _router,
          debugShowCheckedModeBanner: false,
          builder: (context, child) =>
              FToaster(child: child ?? const SizedBox()),
        ),
      ),
    );
  }
}

/// The frame every downloads story uses.
///
/// It mounts the app's real screen inside the phone frame, with the fixture
/// providers in place.
Widget downloadsStoryFrame({
  required Widget screen,
  bool forceDark = true,
  DownloadState Function()? state,
  DownloadSizeIndex Function()? sizes,
}) {
  // The screens read the download concurrency limit from the settings store,
  // so the defaults have to be seeded before the first build — exactly as
  // the app seeds them at startup.
  MiruSettings.seedDefaults();

  return PhoneFrame(
    forceDark: forceDark,
    child: DownloadsHost(
      state: state ?? downloadStateFixture,
      sizes: sizes ?? downloadSizesFixture,
      child: screen,
    ),
  );
}

/// The story for the downloads hub — the app's own `MobileDownloadsHub`.
Widget downloadsHubScreen() => const MobileDownloadsHub();

/// The story for the downloads hub with NOTHING in it.
///
/// The same real screen, on a state with no active downloads and no saved
/// files, so the empty branch of every section is what gets judged.
Widget downloadsHubEmptyScreen() => const MobileDownloadsHub();

/// The frame for the empty hub: the real screen on the empty fixture.
Widget downloadsHubEmptyFrame() => downloadsStoryFrame(
  screen: downloadsHubEmptyScreen(),
  state: emptyDownloadStateFixture,
  sizes: emptyDownloadSizesFixture,
);

/// The story for the full queue — the app's own `MobileFullQueue`.
Widget fullQueueScreen() => const MobileFullQueue();

/// The story for the offline library — the app's own `MobileOfflineLibrary`.
Widget offlineLibraryScreen() => const MobileOfflineLibrary();

/// The story for one offline series — the app's own `OfflineSeriesHost`.
Widget offlineSeriesScreen() => const OfflineSeriesHost(
  package: 'Miruro',
  detailUrl: 'https://example.com/series/shangri-la-frontier',
  title: 'Shangri-La Frontier',
);
