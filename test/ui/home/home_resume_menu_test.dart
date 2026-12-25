// Continue Playing's long-press menu: what it offers, and undoable removal.
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/provider/home/home_stage_provider.dart';
import 'package:miru_alpha/ui/features/home/widget/dashboard/home_resume_rail.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

final _row = History(
  package: 'p',
  url: 'e1',
  detailUrl: 'series',
  type: 'manga',
  episodeGroupId: 0,
  episodeId: 0,
  title: 'Berserk',
  episodeTitle: 'Chapter 1',
  progress: 3,
  totalProgress: 10,
  date: DateTime(2026),
);

class _History extends HistoryPageNotifier {
  final deleted = <String>[];

  @override
  HistoryPageState build() =>
      HistoryPageState(history: [_row], filteredHistory: [_row]);

  @override
  Future<void> persistRemoval(List<History> rows) async =>
      deleted.addAll([for (final r in rows) r.url]);
}

class _Favorites extends FavoritePageNotifier {
  _Favorites(this.saved);
  final bool saved;

  @override
  FavoritePageState build() {
    final favorite = Favorite(
      package: 'p',
      url: 'series',
      type: 'manga',
      title: 'Berserk',
      date: DateTime(2026),
    );
    return FavoritePageState(
      favorites: [if (saved) favorite],
      filteredFavorites: [if (saved) favorite],
      favoriteGroups: [
        FavoriteGroup(
          name: 'Dark',
          date: DateTime(2026),
          favorites: [if (saved) favorite],
        ),
      ],
      selectedFavoriteGroups: const [],
    );
  }
}

void main() {
  setUp(() async {
    MiruSettings.seedDefaultsForTest();
    await I18nStatic.warmUp();
  });

  Future<_History> open(
    WidgetTester tester, {
    required bool saved,
    required int episodes,
  }) async {
    tester.view
      ..physicalSize = const Size(400, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final history = _History();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          historyPageProvider.overrideWith(() => history),
          favoritePageProvider.overrideWith(() => _Favorites(saved)),
          homeStageDetailProvider.overrideWith(
            (_, _) async => Detail(
              package: 'p',
              detailUrl: 'series',
              title: 'Berserk',
              episodes: [
                ExtensionEpisodeGroup(
                  title: '',
                  urls: [
                    for (var i = 1; i <= episodes; i++)
                      ExtensionEpisode(name: 'Chapter $i', url: 'e$i'),
                  ],
                ),
              ],
            ),
          ),
        ],
        child: MaterialApp(
          home: FTheme(
            data: FThemeData(touch: true, colors: FColors.neutralLight),
            child: const FScaffold(
              childPad: false,
              child: SingleChildScrollView(child: HomeResumeRail()),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.longPress(find.text('Berserk'));
    await tester.pumpAndSettle();
    return history;
  }

  testWidgets('resume point, next chapter, detail, tags, remove', (
    tester,
  ) async {
    await open(tester, saved: true, episodes: 2);
    for (final text in [
      'Resume',
      '30% read',
      'Up next',
      'Chapter 2',
      'Go to detail',
      'Tags',
      'Dark',
      'Remove from Continue',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });

  testWidgets('latest chapter, not a favorite: those rows are left out', (
    tester,
  ) async {
    await open(tester, saved: false, episodes: 1);
    expect(find.text('Resume'), findsOneWidget);
    expect(find.text('Up next'), findsNothing);
    expect(find.text('Tags'), findsNothing);
  });

  testWidgets('remove waits for the undo window', (tester) async {
    final history = await open(tester, saved: false, episodes: 1);
    await tester.tap(find.text('Remove from Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Berserk'), findsNothing);
    expect(history.deleted, isEmpty);
    history.undoSeriesRemoval(historySeriesKey(_row));
    await tester.pumpAndSettle();
    expect(find.text('Berserk'), findsOneWidget);
    await tester.pump(kHistoryUndoWindow * 2);
    expect(history.deleted, isEmpty);
  });
}
