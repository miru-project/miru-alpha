// Desktop Downloads: queue order, state per title, actions, saved titles.
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/application_controller_provider.dart';
import 'package:miru_alpha/provider/download/download_sizes_provider.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/provider/home/home_dashboard_provider.dart';
import 'package:miru_alpha/ui/features/download/desktop/desktop_downloads_model.dart';
import 'package:miru_alpha/ui/features/download/desktop/desktop_downloads_page.dart';
import 'package:miru_alpha/ui/features/download/desktop/desktop_queue_view.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

final _theme = ThemeUtils.resolveDarkTheme('neutral', 'none').desktop;

class _Downloads extends DownloadNotifier {
  _Downloads(this.fixture, this.log);
  final DownloadState fixture;
  final List<String> log;

  @override
  AsyncValue<DownloadState> build() => AsyncData(fixture);
  @override
  Future<void> sendAction(
    BuildContext context,
    String id,
    proto.DownloadAction action,
  ) async => log.add('${action.name} $id');
  @override
  Future<void> reorderActive(List<int> ids) async => log.add('ORDER $ids');
  @override
  Future<void> retryFailedTask(proto.DownloadProgress task) async =>
      log.add('RETRY ${task.taskId}');
  @override
  Future<void> removeHistoryEntries(
    List<proto.Download> rows, {
    required bool deleteFiles,
  }) async => log.add('DELETE ${rows.map((r) => r.id).toList()} $deleteFiles');
  @override
  Future<void> refreshActiveStatus() async {}
  @override
  void setDragging(bool dragging) {}
}

class _Sizes extends DownloadSizesNotifier {
  @override
  Future<DownloadSizeIndex> build() async => const DownloadSizeIndex(
    byRow: {'1': 1000000, '2': 2000000, '10': 3000000, '20': 9000000},
    byGroup: {},
  );
}

class _History extends HistoryPageNotifier {
  @override
  HistoryPageState build() =>
      HistoryPageState(history: [], filteredHistory: [], loading: false);
}

class _App extends ApplicationController {
  @override
  ApplicationState build() => ApplicationState(
    themeText: 'dark',
    baseColor: 'neutral',
    primaryColor: 'none',
    themeData: _theme,
    themeMode: ThemeMode.dark,
    language: 'en',
  );
}

proto.DownloadProgress _task(
  int id,
  String title,
  proto.DownloadStatus status, {
  String episode = 'Ep 1',
  proto.DownloadCategory category = proto.DownloadCategory.video,
}) => proto.DownloadProgress(
  taskId: id,
  package: 'p',
  title: '$title-g-$episode',
  key: 'p_g_$episode',
  detailUrl: title,
  status: status,
  category: category,
  progress: 40,
  total: 100,
  error: status == proto.DownloadStatus.FAILED ? 'Link expired' : '',
);

proto.Download _row(
  int id,
  String title,
  String episode, {
  proto.DownloadStatus status = proto.DownloadStatus.COMPLETED,
}) => proto.Download(
  id: id,
  package: 'p',
  title: '$title-g-$episode',
  key: 'p_g_$episode',
  detailUrl: title,
  status: status,
);

final _active = [
  _task(1, 'Alpha', .DOWNLOADING),
  _task(2, 'Alpha', .QUEUED, episode: 'Ep 2'),
  _task(3, 'Alpha', .FAILED, episode: 'Ep 3'),
  _task(4, 'Beta', .PAUSED),
  _task(5, 'Gamma', .QUEUED, category: .manga),
  _task(6, 'Delta', .FAILED),
];

final _saved = [
  _row(10, 'Zed', 'Ep 10'),
  _row(2, 'Zed', 'Ep 2'),
  _row(1, 'Zed', 'Ep 1'),
  _row(20, 'Abc', 'Ep 1'),
  _row(21, 'Nope', 'Ep 1', status: .FAILED),
];

Future<(ProviderContainer, List<String>)> _pump(
  WidgetTester tester, {
  List<proto.DownloadProgress>? active,
  List<proto.Download>? history,
  DownloadsTab? tab,
  String? entry,
  Size size = const Size(1280, 900),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final log = <String>[];
  final c = ProviderContainer(
    overrides: [
      downloadProvider.overrideWith(
        () => _Downloads(
          DownloadState(history: history ?? _saved, active: active ?? _active),
          log,
        ),
      ),
      downloadSizesProvider.overrideWith(_Sizes.new),
      historyPageProvider.overrideWith(_History.new),
      applicationControllerProvider.overrideWith(_App.new),
    ],
  );
  addTearDown(c.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: FTheme(
            data: _theme,
            child: FToaster(child: child!),
          ),
        ),
        home: DesktopDownloadsPage(tab: tab, entry: entry),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
  return (c, log);
}

List<String> _titles(WidgetTester tester) => [
  for (final r in tester.widgetList<DesktopQueueRow>(
    find.byType(DesktopQueueRow),
  ))
    r.entry.title,
];

final _linux = TargetPlatformVariant.only(TargetPlatform.linux);

void main() {
  setUpAll(I18nStatic.warmUp);
  setUp(MiruSettings.seedDefaultsForTest);

  test('one entry per title, in queue order, the busiest task speaks', () {
    final entries = queueEntries(_active);
    expect(entries.map((e) => e.title), ['Alpha', 'Beta', 'Gamma', 'Delta']);
    expect(entries.map((e) => e.state), [
      QueueState.downloading,
      QueueState.paused,
      QueueState.waiting,
      QueueState.failed,
    ]);
    expect(entries.first.lead.taskId, 1);
    expect(entries.first.count(QueueState.failed), 1);
  });

  test('saved: finished only, episodes in natural order, sorts', () {
    List<String> names({
      LibrarySort sort = LibrarySort.newest,
      String query = '',
    }) => savedTitles(
      _saved,
      sizes: const {'20': 9, '1': 1},
      sort: sort,
      query: query,
    ).map((t) => t.title).toList();
    expect(names(), ['Zed', 'Abc']);
    expect(names(sort: LibrarySort.az), ['Abc', 'Zed']);
    expect(names(sort: LibrarySort.size), ['Abc', 'Zed']);
    expect(names(query: ' ZE '), ['Zed']);
    expect(savedTitles(_saved, sizes: const {}).first.rows.map((r) => r.id), [
      1,
      2,
      10,
    ]);
  });

  test('next to play: opened one, then the one after it', () {
    final zed = savedTitles(_saved, sizes: const {}).first;
    History opened(String episode, int progress) => History(
      package: 'p',
      url: '',
      detailUrl: 'Zed',
      type: 'bangumi',
      episodeGroupId: 0,
      episodeId: 0,
      title: 'Zed',
      episodeTitle: episode,
      progress: progress,
      totalProgress: 100,
      date: DateTime(2026),
    );
    expect(nextToPlay(zed, const []), (row: zed.rows[0], resumes: false));
    expect(nextToPlay(zed, [opened('Ep 2', 50)]), (
      row: zed.rows[1],
      resumes: true,
    ));
    expect(nextToPlay(zed, [opened('Ep 2', 100)]), (
      row: zed.rows[2],
      resumes: false,
    ));
  });

  testWidgets('filters narrow, the type switch scopes, clear resets', (
    tester,
  ) async {
    final (c, _) = await _pump(tester);
    expect(_titles(tester), ['Alpha', 'Beta', 'Gamma', 'Delta']);
    await tester.tap(find.text('Failed · 2'));
    await tester.pumpAndSettle();
    expect(_titles(tester), ['Alpha', 'Delta']);
    c.read(homeDashboardProvider.notifier).setType(ExtensionType.manga);
    await tester.pumpAndSettle();
    expect(_titles(tester), isEmpty);
    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(_titles(tester), hasLength(4));
  }, variant: _linux);

  testWidgets('pause stops the waiting first; retry only the failed', (
    tester,
  ) async {
    final (_, log) = await _pump(tester);
    await tester.tap(find.bySemanticsLabel('Pause Alpha'));
    await tester.pumpAndSettle();
    expect(log, ['PAUSE 2', 'PAUSE 1']);
    log.clear();
    await tester.tap(find.bySemanticsLabel('Resume Beta'));
    await tester.tap(find.text('Retry all'));
    await tester.pumpAndSettle();
    expect(log, containsAll(['RESUME 4', 'RETRY 3', 'RETRY 6']));
    expect(log, hasLength(3));
    log.clear();
    await tester.tap(find.text('Pause all'));
    await tester.pumpAndSettle();
    expect(log, ['PAUSE 2', 'PAUSE 5', 'PAUSE 1']);
  }, variant: _linux);

  testWidgets('a full house asks who gives way', (tester) async {
    MiruSettings.seedDefaultsForTest({SettingKey.downloadConcurrent: '1'});
    final (_, log) = await _pump(tester);
    await tester.tap(find.text('Beta'), buttons: kSecondaryMouseButton);
    await tester.pumpAndSettle();
    expect(find.text('Start now'), findsNothing);
    await tester.tap(find.text('Start now, pause Alpha'));
    await tester.pumpAndSettle();
    expect(log, ['ORDER [4, 1, 2, 3, 5, 6]', 'RESUME 4', 'PAUSE 1']);
  }, variant: _linux);

  testWidgets('picking a title shows its episodes; the grip reorders', (
    tester,
  ) async {
    final (_, log) = await _pump(tester);
    expect(find.text('Ep 3'), findsNothing);
    await tester.tap(find.text('Alpha'));
    await tester.pumpAndSettle();
    expect(find.text('Ep 3'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Move Ep 2 to top'));
    await tester.tap(find.text('Beta'));
    await tester.pumpAndSettle();
    expect(find.text('Ep 3'), findsNothing);
    expect(find.text('Beta'), findsNWidgets(2));
    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Beta'), findsOneWidget);
    expect(log, ['ORDER [2, 1, 3, 4, 5, 6]']);
    log.clear();
    final grip = tester.getCenter(find.byIcon(FLucideIcons.gripVertical).last);
    final drag = await tester.startGesture(grip);
    await tester.pump(const Duration(milliseconds: 100));
    for (var i = 0; i < 10; i++) {
      await drag.moveBy(const Offset(0, -26));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await drag.up();
    await tester.pumpAndSettle();
    expect(log, ['ORDER [6, 1, 2, 3, 4, 5]']);
  }, variant: _linux);

  testWidgets('the divider drags and the width is kept', (tester) async {
    await _pump(tester, entry: 'p|Alpha', tab: DownloadsTab.queue);
    double width() => tester.getSize(find.byType(DesktopQueueRow).first).width;
    final before = width();
    await tester.dragFrom(
      Offset(20 + 1240 * 0.6, 600),
      const Offset(-200, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(width(), lessThan(before - 150));
    final saved = MiruSettings.getSettingSync<String>(
      SettingKey.downloadsSplit,
    );
    expect(double.parse(saved), lessThan(0.5));
  }, variant: _linux);

  testWidgets('saved: pick a title, shift-select, delete with files', (
    tester,
  ) async {
    final (_, log) = await _pump(tester, tab: DownloadsTab.saved);
    expect(find.text('Play Ep 1'), findsNothing);
    await tester.tap(find.text('Zed'));
    await tester.pumpAndSettle();
    expect(find.text('Play Ep 1'), findsOneWidget);
    await tester.tap(find.text('Select'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ep 1'));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.tap(find.text('Ep 10'));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    expect(find.text('3 selected'), findsOneWidget);
    await tester.tap(find.text('Delete 3 · 6.0 MB'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete files'));
    await tester.pumpAndSettle();
    expect(log, ['DELETE [1, 2, 10] true']);
    expect(find.text('Select'), findsOneWidget);
    await tester.tap(find.text('Abc'));
    await tester.pumpAndSettle();
    expect(find.text('9.0 MB'), findsOneWidget);
  }, variant: _linux);

  testWidgets('opens on what matters; links open their title', (tester) async {
    await _pump(tester, active: const []);
    expect(find.text('Zed'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await _pump(tester, tab: DownloadsTab.saved, entry: 'p|Abc');
    expect(find.text('9.0 MB'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await _pump(tester, active: const [], history: const []);
    expect(find.text('No Downloads Yet'), findsOneWidget);
    await tester.tap(find.text('Queue'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing is downloading'), findsOneWidget);
  }, variant: _linux);

  testWidgets('narrow window, large text, long names: nothing overflows', (
    tester,
  ) async {
    final long = 'A very long title that never seems to end ' * 4;
    for (final tab in DownloadsTab.values) {
      await _pump(
        tester,
        tab: tab,
        size: const Size(640, 700),
        textScale: 1.3,
        active: [
          _task(1, long, .DOWNLOADING, episode: long),
          _task(2, long, .FAILED),
          _task(3, 'B', .PAUSED),
        ],
        history: [_row(1, long, long), _row(2, 'B', 'Ep 1')],
        entry: 'p|$long',
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
  }, variant: _linux);
}
