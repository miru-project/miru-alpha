import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/provider/application_controller_provider.dart';
import 'package:miru_alpha/provider/backend_connection_provider.dart';
import 'package:miru_alpha/ui/core/scaffold/pane_media.dart';
import 'package:miru_alpha/ui/features/main_page.dart';
import 'package:miru_alpha/ui/features/main_page/shell_nav.dart';
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/utils/router/router_util.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/miru_themes.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

class _Controller extends ApplicationController {
  @override
  ApplicationState build() => ApplicationState(
    themeText: 'dark',
    baseColor: 'zinc',
    primaryColor: 'none',
    themeData: MiruThemes.zinc.dark.touch,
    themeMode: ThemeMode.dark,
    language: 'en',
  );
}

class _Backend extends BackendConnection {
  @override
  Future<void> build() async {}
}

/// What a page is told about its size, and how often it was made.
class _Page extends StatefulWidget {
  const _Page(this.name);

  final String name;
  static int made = 0;
  static Size size = Size.zero;
  static EdgeInsets padding = EdgeInsets.zero;

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  @override
  void initState() {
    super.initState();
    _Page.made++;
  }

  @override
  Widget build(BuildContext context) {
    _Page.size = MediaQuery.sizeOf(context);
    _Page.padding = MediaQuery.paddingOf(context);
    return Text('page ${widget.name}');
  }
}

void main() {
  setUp(() {
    _Page.made = 0;
    MiruSettings.seedDefaultsForTest({SettingKey.downloadPath: '/tmp/x'});
    // stands for a touch device
    ThemeUtils.mobilePreviewWidth = 1;
  });
  tearDown(() => ThemeUtils.mobilePreviewWidth = null);

  Future<void> resize(WidgetTester tester, Size size) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pump();
    // the nav icons' own animation
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> pumpShell(WidgetTester tester, Size size) async {
    await resize(tester, size);
    final router = GoRouter(
      initialLocation: '/0',
      routes: [
        StatefulShellRoute.indexedStack(
          // the app's own wrapper: it goes around the rail as well
          pageBuilder: (_, state, shell) => RouterUtil.noTransitionPage(
            state: state,
            child: Scaffold(body: MainPage(child: shell)),
          ),
          branches: [
            for (var i = 0; i < 5; i++)
              StatefulShellBranch(
                routes: [GoRoute(path: '/$i', builder: (_, _) => _Page('$i'))],
              ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          applicationControllerProvider.overrideWith(_Controller.new),
          backendConnectionProvider.overrideWith(_Backend.new),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          builder: (_, child) =>
              FTheme(data: MiruThemes.zinc.dark.touch, child: child!),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('tablet: rail beside a page that knows its own width', (
    tester,
  ) async {
    await pumpShell(tester, const Size(1280, 800));
    expect(find.byType(ShellNavRail), findsOneWidget);
    expect(find.byType(ShellBottomBar), findsNothing);
    expect(_Page.size.width, 1280 - ShellNavRail.width);

    await tester.tap(find.byKey(const ValueKey('nav-2')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('page 2'), findsOneWidget);
  });

  testWidgets('a tablet page has a least inset, a phone the safe area only', (
    tester,
  ) async {
    await pumpShell(tester, const Size(1280, 800));
    expect(_Page.padding, PaneMedia.minInset);
    expect(tester.getSize(find.byType(ShellNavRail)).width, ShellNavRail.width);
    await resize(tester, const Size(412, 915));
    expect(_Page.padding, EdgeInsets.zero);
    // a bigger safe area is used as it is, not added to
    tester.view.padding = const FakeViewPadding(top: 35);
    await resize(tester, const Size(1280, 800));
    expect(_Page.padding, PaneMedia.minInset.copyWith(top: 35));
  });

  testWidgets('phone, either way up: tabs along the bottom', (tester) async {
    await pumpShell(tester, const Size(412, 915));
    expect(find.byType(ShellBottomBar), findsOneWidget);
    await resize(tester, const Size(915, 412));
    expect(find.byType(ShellBottomBar), findsOneWidget);
    expect(find.byType(ShellNavRail), findsNothing);
  });

  testWidgets('turning or splitting the screen keeps the open page', (
    tester,
  ) async {
    await pumpShell(tester, const Size(1280, 800));
    final made = _Page.made;
    await resize(tester, const Size(800, 1280));
    expect(find.byType(ShellNavRail), findsOneWidget);
    await resize(tester, const Size(500, 800));
    expect(find.byType(ShellBottomBar), findsOneWidget);
    expect(_Page.made, made);
  });

  testWidgets('a mouse at the same size gets the desktop layout', (
    tester,
  ) async {
    ThemeUtils.mobilePreviewWidth = null;
    late bool mobile, tablet, twoPane;
    await resize(tester, const Size(1280, 800));
    await tester.pumpWidget(
      MaterialApp(
        home: FTheme(
          data: MiruThemes.zinc.dark.desktop,
          child: Builder(
            builder: (context) {
              mobile = DeviceUtil.isMobileLayout(context);
              tablet = DeviceUtil.isTabletLayout(context);
              twoPane = DeviceUtil.isTwoPane(context);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    expect((mobile, tablet, twoPane), (false, false, false));
  });

  testWidgets('outside full screen a tablet turns freely, a phone does not', (
    tester,
  ) async {
    await resize(tester, const Size(1280, 800));
    expect(DeviceUtil.restOrientations, DeviceOrientation.values);
    await resize(tester, const Size(412, 915));
    expect(DeviceUtil.restOrientations, [DeviceOrientation.portraitUp]);
  });
}
