import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/router/push_tab.dart';
import 'package:miru_alpha/utils/theme/miru_themes.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

final _meta = ExtensionMeta(
  name: 'S',
  version: '1',
  author: '',
  license: '',
  lang: 'en',
  packageName: 's',
  webSite: '',
  tags: const [],
  api: '2',
  type: ExtensionType.bangumi,
);

/// Room the page was given, by name.
final _width = <String, double>{};

class _List extends StatefulWidget {
  const _List();

  static int made = 0;

  @override
  State<_List> createState() => _ListState();
}

class _ListState extends State<_List> {
  @override
  void initState() {
    super.initState();
    _List.made++;
  }

  @override
  Widget build(BuildContext context) {
    _width['list'] = MediaQuery.widthOf(context);
    return ColoredBox(
      color: context.theme.colors.background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const HeaderBack(),
          for (final t in ['a', 'b'])
            FButton(
              onPress: () =>
                  pushDetail(context, DetailParam(meta: _meta, url: t)),
              child: Text('open $t'),
            ),
        ],
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail(this.url);

  final String url;

  @override
  Widget build(BuildContext context) {
    _width['detail'] = MediaQuery.widthOf(context);
    return ColoredBox(
      color: context.theme.colors.background,
      child: Column(
        children: [
          HeaderBack(key: const Key('close'), close: PaneRoot.of(context)),
          Text('detail $url'),
        ],
      ),
    );
  }
}

void main() {
  const land = Size(1200, 800), upright = Size(720, 1280);

  setUp(() {
    _List.made = 0;
    _width.clear();
    ThemeUtils.mobilePreviewWidth = 1;
  });
  tearDown(() => ThemeUtils.mobilePreviewWidth = null);

  Future<void> turn(WidgetTester tester, Size size) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpAndSettle();
  }

  Future<GoRouter> pump(WidgetTester tester, Size size) async {
    await turn(tester, size);
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => shell,
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(path: '/home', builder: (_, _) => const Text('home')),
                GoRoute(
                  path: '/list',
                  pageBuilder: (_, state) => NoTransitionPage(
                    key: state.pageKey,
                    child: MasterPane(
                      pageKey: state.pageKey,
                      child: const _List(),
                    ),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/search/single/detail',
                  pageBuilder: (_, state) => DetailPage(
                    key: state.pageKey,
                    child: _Detail((state.extra! as DetailParam).url),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(
          routerConfig: router,
          builder: (_, child) =>
              FTheme(data: MiruThemes.zinc.dark.touch, child: child!),
        ),
      ),
    );
    router.push('/list');
    await tester.pumpAndSettle();
    return router;
  }

  Future<void> tap(WidgetTester tester, Finder at) async {
    await tester.tap(at);
    await tester.pumpAndSettle();
  }

  testWidgets('landscape: the page stays on the left, the title beside it', (
    tester,
  ) async {
    await pump(tester, land);
    expect(_width['list'], 1200);

    await tap(tester, find.text('open a'));
    expect(find.text('detail a'), findsOneWidget);
    expect(find.text('open a'), findsOneWidget);
    expect(_width['list'], 420);
    expect(_width['detail'], 780);
    expect(tester.getTopLeft(find.byType(_Detail)).dx, 420);
    expect(_List.made, 1);
  });

  testWidgets('opening and closing: the two edges move as one', (tester) async {
    await pump(tester, land);
    double listEnd() => tester.getTopRight(find.byType(_List)).dx;
    double titleStart() => tester.getTopLeft(find.byType(_Detail)).dx;

    Future<List<double>> run(Finder button) async {
      await tester.tap(button);
      final seen = <double>[];
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 10));
        // forui waits a moment before it takes a tap
        if (find.byType(_Detail).evaluate().isEmpty) continue;
        seen.add(listEnd());
        // a frame's difference at most
        expect(titleStart(), closeTo(listEnd(), 130));
      }
      return seen;
    }

    final opening = await run(find.text('open a'));
    expect(opening.last, 420);
    expect(opening.where((x) => x > 430 && x < 1190), isNotEmpty);
    for (var i = 1; i < opening.length; i++) {
      expect(opening[i], lessThanOrEqualTo(opening[i - 1]));
    }
    await run(find.byKey(const Key('close')));
    await tester.pumpAndSettle();
    expect(listEnd(), 1200);
    expect(_List.made, 1);
  });

  testWidgets('no motion where the system asks for none', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pump(tester, land);
    await tester.tap(find.text('open a'));
    // the tap itself, then one frame
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    expect(_width['list'], 420);
    expect(tester.getTopLeft(find.byType(_Detail)).dx, 420);
  });

  testWidgets('another title takes the place of the open one', (tester) async {
    await pump(tester, land);
    await tap(tester, find.text('open a'));
    await tap(tester, find.text('open b'));
    expect(find.text('detail b'), findsOneWidget);
    expect(find.text('detail a', skipOffstage: false), findsNothing);

    await tap(tester, find.byKey(const Key('close')));
    expect(find.byType(_Detail), findsNothing);
    expect(_width['list'], 1200);
    expect(_List.made, 1);
  });

  testWidgets('back on the left page leaves it, open title and all', (
    tester,
  ) async {
    await pump(tester, land);
    await tap(tester, find.text('open a'));
    await tap(tester, find.byType(HeaderBack).first);
    expect(find.text('home'), findsOneWidget);
    expect(find.byType(_List, skipOffstage: false), findsNothing);
    expect(find.byType(_Detail, skipOffstage: false), findsNothing);
  });

  testWidgets('system back closes the title only', (tester) async {
    await pump(tester, land);
    await tap(tester, find.text('open a'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(_Detail), findsNothing);
    expect(find.text('open a'), findsOneWidget);
  });

  testWidgets('turned upright the title covers the page, and back', (
    tester,
  ) async {
    await pump(tester, land);
    await tap(tester, find.text('open a'));
    await turn(tester, upright);
    expect(_width['detail'], 720);
    expect(find.text('open a'), findsNothing);

    await turn(tester, land);
    expect(find.text('detail a'), findsOneWidget);
    await tap(tester, find.text('open b'));
    expect(find.text('detail b'), findsOneWidget);
    expect(_List.made, 1);
  });

  testWidgets('opened upright, then turned: both show', (tester) async {
    await pump(tester, upright);
    await tap(tester, find.text('open a'));
    expect(find.text('open a'), findsNothing);
    await turn(tester, land);
    expect(find.text('open a').hitTestable(), findsOneWidget);
    expect(find.text('detail a').hitTestable(), findsOneWidget);
  });

  testWidgets('phone: covers the page', (tester) async {
    await pump(tester, const Size(412, 915));
    await tap(tester, find.text('open a'));
    expect(_width['detail'], 412);
    expect(find.text('open a'), findsNothing);
    await tap(tester, find.byKey(const Key('close')));
    expect(find.text('open a'), findsOneWidget);
  });
}
