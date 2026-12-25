import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/model/watch_result.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/provider/watch/video_player_provider.dart';
import 'package:miru_alpha/provider/watch/watch_pip_provider.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_pip_host.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

/// No engine; counts how often it is built and let go.
class _Player extends VideoPlayerNotifier {
  static int built = 0, gone = 0;

  @override
  VideoPlayerTickState build(
    String? mediaUrl, {
    Map<String, String>? headers,
    Size? initialRatio,
    ExtensionBangumiWatchTorrent? torrent,
    String? localPath,
    Map<String, String> qualityMap = const {},
  }) {
    built++;
    ref.onDispose(() => gone++);
    return VideoPlayerTickState(
      isPlaying: true,
      position: const Duration(minutes: 5),
      duration: const Duration(minutes: 20),
    );
  }

  @override
  void playOrPause() => state = state.copyWith(isPlaying: !state.isPlaying);
}

class _History extends HistoryPageNotifier {
  static final saved = <History>[];

  @override
  HistoryPageState build() =>
      HistoryPageState(history: const [], filteredHistory: const []);

  @override
  Future<void> addHistory(History history) async => saved.add(history);
}

WatchParams _params({int episode = 0, String show = 'https://x'}) =>
    WatchParams(
      meta: ExtensionMeta(
        name: 'ExampleA',
        version: '1',
        author: 't',
        license: 'MIT',
        lang: 'en',
        packageName: 'test.pkg',
        webSite: 'https://example.com',
        description: '',
        tags: const [],
        api: 'v2',
        type: ExtensionType.bangumi,
      ),
      type: ExtensionType.bangumi,
      url: '',
      selectedGroupIndex: 0,
      selectedEpisodeIndex: episode,
      name: 'Show',
      detailImageUrl: '',
      detailUrl: show,
      savePath: null,
      epGroup: [
        ExtensionEpisodeGroup(
          title: 'S1',
          urls: [
            for (var i = 1; i <= 3; i++)
              ExtensionEpisode(name: 'Episode $i', url: '$show/$i'),
          ],
        ),
      ],
    );

final _vid = videoPlayerProvider(null);
const _screen = Size(400, 800);
const _picture = Key('picture');

void main() {
  late ProviderContainer c;
  late List<WatchParams> opened;

  Future<void> pump(WidgetTester tester, {Widget? page}) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          home: FTheme(
            data: ThemeUtils.resolveTheme('zinc', 'none').touch,
            child: WatchPipHost(
              onOpen: opened.add,
              surface: const ColoredBox(key: _picture, color: Colors.teal),
              child: page ?? const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }

  WatchPipSession session(WatchParams param) => WatchPipSession(
    param: param,
    result: WatchResult(data: null),
    vidPr: _vid,
    url: 'https://x/1',
  );

  Future<void> float(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = _screen;
    addTearDown(tester.view.reset);
    c = ProviderContainer(
      overrides: [
        _vid.overrideWith(_Player.new),
        historyPageProvider.overrideWith(_History.new),
      ],
    );
    addTearDown(c.dispose);
    _Player.built = _Player.gone = 0;
    _History.saved.clear();
    opened = [];
    // the page holds the player until it hands it over
    await pump(
      tester,
      page: Consumer(builder: (_, ref, _) => Text('${ref.watch(_vid).ratio}')),
    );
    c.read(watchPipProvider.notifier).float(session(_params()));
    await tester.pump();
    expect(tester.getSize(find.byKey(_picture)).width, _screen.width);
    await pump(tester);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Rect window(WidgetTester tester) => tester.getRect(find.byKey(_picture));

  testWidgets('the page\'s player lives on in the bottom right corner', (
    tester,
  ) async {
    await float(tester);
    final at = window(tester);
    expect(at.right, _screen.width - 12);
    // clear of the tab bar
    expect(at.bottom, lessThan(_screen.height - 70));
    expect((_Player.built, _Player.gone), (1, 0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a flick sends it to the nearest corner', (tester) async {
    await float(tester);
    await tester.fling(find.byKey(_picture), const Offset(-120, -260), 1200);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final at = window(tester);
    expect(at.left, 12);
    expect(at.top, 60);
    expect(opened, isEmpty);
  });

  testWidgets('play / pause and close stay clear of opening', (tester) async {
    await float(tester);
    final at = window(tester);
    await tester.tapAt(at.bottomLeft + const Offset(4, -8));
    await tester.pump();
    expect(c.read(_vid).isPlaying, isFalse);
    await tester.tapAt(at.topRight + const Offset(-12, 12));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(_picture), findsNothing);
    expect(opened, isEmpty);
    expect(_Player.gone, 1);
    expect(_History.saved.single.progress, 300);
    expect(_History.saved.single.url, 'https://x/1');
  });

  testWidgets('a tap opens the page once, then the page takes over', (
    tester,
  ) async {
    await float(tester);
    await tester.tapAt(window(tester).center);
    await tester.tapAt(window(tester).center);
    expect(opened, hasLength(1));
    // the page is up
    await pump(
      tester,
      page: Consumer(builder: (_, ref, _) => Text('${ref.watch(_vid).ratio}')),
    );
    c.read(watchPipProvider.notifier).giveBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.byKey(_picture), findsNothing);
    expect((_Player.built, _Player.gone), (1, 0));
    expect(_History.saved, isEmpty);
  });

  testWidgets('pulled off the page it follows the finger to that corner', (
    tester,
  ) async {
    await float(tester);
    final pip = c.read(watchPipProvider.notifier);
    final param = _params();
    pip.close();
    await tester.pump();

    pip.pullStart(session(param), const Offset(200, 100));
    await tester.pump();
    await tester.pump();
    expect(window(tester).width, _screen.width);
    pip.pullTo(const Offset(120, 300));
    await tester.pump();
    final half = window(tester);
    expect(half.width, inExclusiveRange(224, 400));
    expect(half.contains(const Offset(120, 300)), isTrue);
    expect(pip.pullEnd(0), isTrue);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(window(tester).left, closeTo(12, .01));
    expect(window(tester).bottom, greaterThan(_screen.height / 2));

    // a short pull goes back onto the page, nothing floats
    pip.close();
    await tester.pump();
    pip.pullStart(session(param), const Offset(200, 100));
    pip.pullTo(const Offset(200, 140));
    await tester.pump();
    await tester.pump();
    expect(pip.pullEnd(0), isFalse);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(c.read(watchPipProvider), isNull);
  });

  testWidgets('a pull cut short goes back, nothing is left behind', (
    tester,
  ) async {
    await float(tester);
    final pip = c.read(watchPipProvider.notifier);
    pip.dropPull(_vid);
    expect(pip.active, isTrue, reason: 'floating is not a pull');
    pip.close();
    await tester.pump();
    pip.pullStart(session(_params()), const Offset(200, 100));
    pip.pullTo(const Offset(200, 300));
    await tester.pump();
    await tester.pump();
    pip.dropPull(_vid);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(c.read(watchPipProvider), isNull);
    expect(find.byKey(_picture), findsNothing);
  });

  testWidgets('flicked down it is gone, its place saved', (tester) async {
    await float(tester);
    await tester.fling(find.byKey(_picture), const Offset(0, 90), 1200);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(c.read(watchPipProvider), isNull);
    expect(_Player.gone, 1);
    expect(_History.saved.single.progress, 300);
  });

  testWidgets('a pinch sizes it and it stays that size', (tester) async {
    await float(tester);
    final at = window(tester);
    final a = await tester.startGesture(at.center - const Offset(20, 0));
    final b = await tester.startGesture(at.center + const Offset(20, 0));
    await a.moveBy(const Offset(-30, 0));
    await b.moveBy(const Offset(30, 0));
    await tester.pump();
    await a.up();
    await b.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(window(tester).width, greaterThan(at.width + 40));
    expect(window(tester).right, closeTo(_screen.width - 12, .01));
    expect(opened, isEmpty);
  });

  test('only the same episode of the same show goes back to it', () {
    final s = session(_params(episode: 2));
    expect(s.matches(s.param), isTrue, reason: 'its own page');
    expect(s.matches(_params()), isTrue);
    expect(s.matches(_params(episode: 1)), isFalse);
    expect(s.matches(_params(show: 'https://y')), isFalse);
  });
}
