import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/mobile_detail_silverlist.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

void main() {
  testWidgets('a reversed episode keeps its source index when opening watch', (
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
          urls: [
            ExtensionEpisode(name: 'First', url: 'https://example.com/1'),
            ExtensionEpisode(name: 'Second', url: 'https://example.com/2'),
            ExtensionEpisode(name: 'Third', url: 'https://example.com/3'),
          ],
        ),
      ],
    );
    final detailProvider = detialProvider(detailUrl, meta: meta);
    WatchParams? opened;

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
        GoRoute(
          path: '/watch',
          builder: (_, state) {
            opened = state.extra! as WatchParams;
            return const SizedBox.shrink();
          },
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

    await tester.tap(find.byIcon(FLucideIcons.arrowDown01));
    await tester.pumpAndSettle();

    expect(find.text('Third'), findsOneWidget);
    await tester.tap(find.text('Third'));
    await tester.pumpAndSettle();

    expect(opened, isNotNull);
    expect(opened!.url, 'https://example.com/3');
    expect(
      opened!.selectedEpisodeIndex,
      2,
      reason: 'the visual row index must not replace the episode source index',
    );
    expect(opened!.selectedGroupIndex, 0);
  });
}
