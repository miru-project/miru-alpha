// Home trending rail: header source picker swaps the catalogue; TMDB without
// a key shows the key hint instead of the generic offline text.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/home_banner_model.dart';
import 'package:miru_alpha/model/home_trending_model.dart';
import 'package:miru_alpha/provider/home/home_trending_provider.dart';
import 'package:miru_alpha/ui/features/home/widget/dashboard/home_trending_rail.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/tracking/tmdb.dart';

/// Fixture catalogue per source; TMDB optionally fails with no key.
class _FakeTrending extends HomeTrending {
  _FakeTrending({this.tmdbNoKey = false});

  final bool tmdbNoKey;

  @override
  Future<List<HomeTrendingItem>> build() async {
    final source = ref.watch(homeTrendingSourceProvider);
    if (source == HomeBannerSource.tmdb) {
      if (tmdbNoKey) throw const TmdbApiKeyMissingException();
      return [
        HomeTrendingItem.fromTmdbResult({
          'id': 1,
          'media_type': 'movie',
          'title': 'Tmdb Movie',
          'vote_average': 7.5,
        }, (p) => p),
      ];
    }
    return const [
      HomeTrendingItem(
        id: 'anilist:1',
        title: 'Anilist Show',
        format: HomeBannerFormat.anime,
        score: 8.1,
      ),
    ];
  }
}

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  bool tmdbNoKey = false,
}) async {
  final container = ProviderContainer(
    overrides: [
      homeTrendingProvider.overrideWith(
        () => _FakeTrending(tmdbNoKey: tmdbNoKey),
      ),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: FTheme(
          data: FThemeData(touch: true, colors: FColors.neutralLight),
          child: const Scaffold(
            body: SingleChildScrollView(child: HomeTrendingRail()),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Future<void> _pickSource(WidgetTester tester, String label) async {
  await tester.tap(find.byIcon(FLucideIcons.chevronDown));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  setUp(MiruSettings.seedDefaultsForTest);

  testWidgets('defaults to AniList', (tester) async {
    await _pump(tester);
    expect(find.text('Anilist Show'), findsOneWidget);
    expect(find.text('Tmdb Movie'), findsNothing);
  });

  testWidgets('menu lists every source; picking TMDB swaps the rail', (
    tester,
  ) async {
    final container = await _pump(tester);
    await tester.tap(find.byIcon(FLucideIcons.chevronDown));
    await tester.pumpAndSettle();
    expect(find.text('TMDB'), findsOneWidget);

    await tester.tap(find.text('TMDB'));
    await tester.pumpAndSettle();

    expect(container.read(homeTrendingSourceProvider), HomeBannerSource.tmdb);
    expect(find.text('Tmdb Movie'), findsOneWidget);
    expect(find.text('Anilist Show'), findsNothing);
    // Menu closed after the pick.
    expect(find.text('TMDB'), findsNothing);
  });

  testWidgets('TMDB without a key shows the key hint, not offline', (
    tester,
  ) async {
    await _pump(tester, tmdbNoKey: true);
    await _pickSource(tester, 'TMDB');
    expect(find.byIcon(FLucideIcons.keyRound), findsOneWidget);
    expect(find.byIcon(FLucideIcons.cloudAlert), findsNothing);
  });
}
