import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/ui/features/detail/widget/mobile_detail_silverlist.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await I18nStatic.warmUp();
  });

  testWidgets('the detail chapter list uses chapter terminology', (
    tester,
  ) async {
    const detailUrl = 'https://example.com/detail';
    final meta = ExtensionMeta(
      name: 'Source',
      version: '1',
      author: 'author',
      license: 'MIT',
      lang: 'en',
      packageName: 'source',
      webSite: 'https://example.com',
      tags: [],
      api: 'v2',
      type: ExtensionType.bangumi,
    );
    final detail = Detail(
      title: 'Show',
      detailUrl: detailUrl,
      package: meta.packageName,
      episodes: [
        ExtensionEpisodeGroup(
          title: 'Episodes',
          urls: [ExtensionEpisode(name: '0', url: 'https://example.com/1')],
        ),
      ],
    );
    final detailProvider = detialProvider(detailUrl, meta: meta);

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => CustomScrollView(
            slivers: [
              MobileDetailSilverlist(
                detail: detail,
                meta: meta,
                detailUrl: detailUrl,
                detailPr: detailProvider,
              ),
            ],
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          detailProvider.overrideWithValue(
            DetialState(selectedGroup: ValueNotifier(0)),
          ),
          downloadProvider.overrideWithValue(AsyncData(DownloadState())),
        ],
        child: FTheme(
          data: ThemeUtils.resolveTheme('zinc', 'none').touch,
          child: MaterialApp.router(routerConfig: router),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Chapters'), findsOneWidget);
    // The section header and the row labels use chapter terminology. The
    // group select still shows the SOURCE's own group title (the fixture's
    // "Episodes" group) — that is backend data, not app wording.
    expect(find.text('Chapter 1'), findsOneWidget);
    expect(find.text('Episode 1'), findsNothing);
  });
}
