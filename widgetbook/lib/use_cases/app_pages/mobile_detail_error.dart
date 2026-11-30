/// The real mobile detail page (`DetailLoadingPage`) in its failed-to-fetch
/// states, mounted over seeded provider overrides like the other app pages so
/// what gets reviewed is exactly what ships.
///
/// Two failure layers exist and both are shown, neither as a full-page error:
/// the route-phase `fetchDetailProvider` failure (the loading scaffold keeps
/// the tapped card's title/cover; the retry tile replaces the unfetchable
/// sections) and the `Detial` provider error (the loaded hero stays, the
/// retry tile replaces the section).
library;

import 'dart:convert';

import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/network.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/application_controller_provider.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/ui/features/detail/detail_loading_page.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/miru_themes.dart';
import 'package:widgetbook/widgetbook.dart';

import '../use_case_harness.dart';
import 'app_pages.dart' show FakeApplicationController;

const _pkg = 'test.pkg';
const _url = 'https://example.com/one-piece';

WidgetbookComponent mobileDetailErrorComponent() {
  return WidgetbookComponent(
    name: 'Detail page · mobile (app)',
    useCases: [
      WidgetbookUseCase(
        name: 'Failed to fetch — retry tile',
        builder: (context) => _story(context, routeFetchFailed: false),
      ),
      WidgetbookUseCase(
        name: 'Failed to fetch — card info + retry',
        builder: (context) => _story(context, routeFetchFailed: true),
      ),
    ],
  );
}

ExtensionMeta _meta() => ExtensionMeta(
  name: 'ExampleA',
  version: '2.0.0',
  author: 't',
  license: 'MIT',
  lang: 'en',
  packageName: _pkg,
  webSite: 'https://example.com',
  description: 'test provider',
  tags: const [],
  api: 'v2',
  type: ExtensionType.bangumi,
);

proto.Detail _protoDetail() {
  final fixture = proto.Detail()
    ..title = 'One Piece'
    ..cover = 'https://picsum.photos/seed/onepiece/224/320'
    ..desc = 'A long description that wraps to a few lines on a phone.'
    ..detailUrl = _url
    ..package = _pkg
    ..episodes = jsonEncode([
      {
        'title': 'Season 1',
        'urls': [
          for (var i = 1; i <= 6; i++)
            {'name': 'Episode $i', 'url': '$_url/ep$i'},
        ],
      },
    ]);
  fixture.tags.addAll(['Action', 'Adventure', 'Fantasy', 'Shounen']);
  return fixture;
}

/// The tapped grid card whose data the loading scaffold carries into the
/// failed state.
ExtensionListItem _cardItem() => ExtensionListItem()
  ..title = 'One Piece'
  ..cover = 'https://picsum.photos/seed/onepiece/224/320';

/// [Detial] frozen in the failed-to-fetch state the app reaches when the DB
/// has no row and the extension fetch failed. Retry and pull-to-refresh are
/// inert: the catalog has no backend to recover from.
class _FailedDetial extends Detial {
  @override
  DetialState build(String detailUrl, {required ExtensionMeta meta}) {
    return DetialState(
      selectedGroup: ValueNotifier<int>(0),
      status: DetialStatus.error,
      lastError: 'gRPC error 14, UNAVAILABLE: connection refused',
      lastErrorStack: StackTrace.current,
    );
  }

  @override
  Future<void> retry() async {}

  @override
  Future<bool> refreshFromExtension() async => false;
}

Widget _story(BuildContext context, {required bool routeFetchFailed}) {
  MiruSettings.seedDefaults();
  final meta = _meta();
  final platform = context.theme.colors.brightness == Brightness.dark
      ? MiruThemes.zinc.dark
      : MiruThemes.zinc.light;
  final container = ProviderContainer(
    overrides: [
      if (routeFetchFailed)
        fetchDetailProvider(_pkg, _url).overrideWith((ref) async {
          // An Error, not an Exception: riverpod's default retry only
          // skips retrying for Error subtypes, and a retried failure
          // flips the page back to its loading skeleton.
          //
          // Hold the loading scaffold for a beat first so the
          // loading->error transition is watchable in the catalog.
          await Future<void>.delayed(const Duration(milliseconds: 1200));
          throw StateError('gRPC unavailable: connection refused');
        })
      else
        fetchDetailProvider(_pkg, _url).overrideWith(
          (ref) => MiruCoreEndpoint.detailFromProto(_protoDetail()),
        ),
      detialProvider(_url, meta: meta).overrideWith(_FailedDetial.new),
      applicationControllerProvider.overrideWith(
        () => FakeApplicationController(
          ApplicationState(
            themeText: 'light',
            baseColor: 'zinc',
            primaryColor: 'zinc',
            themeData: platform.touch,
            themeMode: ThemeMode.light,
            language: 'en',
          ),
        ),
      ),
    ],
  );
  // The page's route-error branch builds the desktop header's breadcrumb,
  // which calls GoRouter.of — the frame needs a real router, not just
  // PhoneFrame's Navigator.
  return PhoneFrame(
    child: UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        routerConfig: GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => Scaffold(
                backgroundColor: platform.touch.colors.background,
                body: DetailLoadingPage(
                  meta: meta,
                  detailUrl: _url,
                  items: routeFetchFailed ? [_cardItem()] : null,
                  index: 0,
                ),
              ),
            ),
            for (final path in const [
              '/mobileWebView',
              '/search/single',
              '/search/single/detail',
              '/watch',
            ])
              GoRoute(
                path: path,
                builder: (_, _) => Scaffold(body: Center(child: Text(path))),
              ),
          ],
        ),
      ),
    ),
  );
}
