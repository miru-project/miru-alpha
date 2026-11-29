/// The real mobile detail page (`DetailLoadingPage`) in its failed-to-fetch
/// states, mounted over seeded provider overrides like the other app pages so
/// what gets reviewed is exactly what ships.
///
/// Two failure layers exist and both are shown: the route-phase
/// `fetchDetailProvider` error (full-page `ErrorDisplay.grpc`) and the
/// `Detial` provider error (the section-level retry tile).
library;

import 'dart:convert';

import 'package:forui/forui.dart';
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
import 'package:miru_alpha/utils/core/i18n.dart';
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
        name: 'Failed to fetch — route error screen',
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

proto.Detail _protoDetail() => proto.Detail()
  ..title = 'One Piece'
  ..cover = ''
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

/// [Detial] frozen in the failed-to-fetch state the app reaches when the DB
/// has no row and the extension fetch failed. Retry and pull-to-refresh are
/// inert: the catalog has no backend to recover from.
class _FailedDetial extends Detial {
  @override
  DetialState build(String detailUrl, {required ExtensionMeta meta}) {
    return DetialState(
      selectedGroup: ValueNotifier<int>(0),
      status: DetialStatus.error,
      lastError: 'detail.load_failed'.i18n,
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
        fetchDetailProvider(_pkg, _url).overrideWith(
          (ref) async =>
              throw Exception('gRPC unavailable: connection refused'),
        )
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
  return PhoneFrame(
    child: UncontrolledProviderScope(
      container: container,
      child: DetailLoadingPage(meta: meta, detailUrl: _url),
    ),
  );
}
