// A chapter that will not load still leads to the title's page.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/ui/features/watch/load_entry.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

class _Fails extends WatchSession {
  @override
  Future<void> load({
    required String watchUrl,
    required String detailUrl,
    required ExtensionMeta meta,
    String? mirrorUrl,
  }) async => state = AsyncError('gone', StackTrace.empty);
}

class _History extends HistoryPageNotifier {
  @override
  HistoryPageState build() =>
      HistoryPageState(history: const [], filteredHistory: const []);
}

void main() {
  setUpAll(I18nStatic.warmUp);
  setUp(MiruSettings.seedDefaultsForTest);

  testWidgets('error screen: back and go to detail', (tester) async {
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // the wakelock plugin has no platform here
    tester.binding.defaultBinaryMessenger.setMockMessageHandler(
      'dev.flutter.pigeon.wakelock_plus_platform_interface.WakelockPlusApi.toggle',
      (_) async => const StandardMessageCodec().encodeMessage(<Object?>[null]),
    );
    final param = WatchParams(
      meta: ExtensionMeta(
        name: 'S',
        version: '1',
        author: 't',
        license: 'MIT',
        lang: 'en',
        packageName: 'p',
        webSite: '',
        tags: const [],
        api: 'v2',
        type: ExtensionType.manga,
      ),
      type: ExtensionType.manga,
      url: 'u1',
      selectedGroupIndex: 0,
      selectedEpisodeIndex: 0,
      name: 'A title long enough to run out of the header on a phone',
      detailImageUrl: '',
      detailUrl: 'd',
      savePath: null,
      epGroup: [
        ExtensionEpisodeGroup(
          title: 'Main',
          urls: [ExtensionEpisode(name: 'Chapter 1', url: 'u1')],
        ),
      ],
    );
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/watch',
          builder: (_, _) => WatchLoadEntry(param: param),
        ),
        GoRoute(path: '/home', builder: (_, _) => const Text('history')),
        GoRoute(
          path: '/search/single/detail',
          builder: (_, state) =>
              Text('detail ${(state.extra! as DetailParam).url}'),
        ),
      ],
    );
    addTearDown(router.dispose);
    final container = ProviderContainer(
      overrides: [
        watchSessionProvider.overrideWith(_Fails.new),
        historyPageProvider.overrideWith(_History.new),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          builder: (_, child) => FTheme(
            data: ThemeUtils.resolveDarkTheme('zinc', 'none').touch,
            child: child!,
          ),
        ),
      ),
    );
    router.push('/watch');
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.takeException(), isNull);
    await tester.tap(find.textContaining('A title long'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('detail d'), findsOneWidget);
    // the reader session ends in a microtask, before the container goes
    await tester.pumpWidget(const SizedBox());
  });
}
