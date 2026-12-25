import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/data/services/trackers/tracker.dart';
import 'package:miru_alpha/domain/models/tracking.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/tracking/tmdb.dart';

class TmdbTracker extends Tracker {
  const TmdbTracker();

  /// Pages of one list asked for at a time (20 titles each).
  static const _parallelPages = 5;

  @override
  String get id => 'tmdb';

  @override
  String get name => 'TMDB';

  @override
  proto.TrackerProvider get provider => .TRACKER_PROVIDER_TMDB;

  @override
  Widget logo({required double size, required Color color}) =>
      Icon(FLucideIcons.clapperboard, size: size, color: color);

  @override
  List<TrackingMedia> get media => const [.movie, .tv];

  @override
  bool get ready => TMDBProvider.hasCredential;

  @override
  Future<Uri> loginPage() => TMDBProvider.loginPage();

  @override
  Future<DomainTrackingAccount?> account(Ref ref) async =>
      ready ? TMDBProvider.getAccount() : null;

  @override
  Future<void> logout(Ref ref) => TMDBProvider.logout();

  @override
  Future<TrackingLists> lists(
    Ref ref,
    DomainTrackingAccount account,
    TrackingMedia media,
  ) async {
    final language =
        MiruSettings.getSetting<String>(SettingKey.language) == 'zh'
        ? 'zh-CN'
        : 'en-US';
    const lists = [
      TrackingList.watchlist,
      TrackingList.favorite,
      TrackingList.rated,
    ];
    final loaded = await Future.wait([
      for (final list in lists)
        allPages(
          (page) => TMDBProvider.getListPage(
            account: account,
            list: list.name,
            media: media,
            language: language,
            page: page,
          ),
        ),
    ]);
    return {for (final (i, list) in lists.indexed) list: loaded[i]};
  }

  @visibleForTesting
  static Future<List<DomainTrackingEntry>> allPages(
    Future<({List<DomainTrackingEntry> items, int pages})> Function(int page)
    load,
  ) async {
    final first = await load(1);
    final items = [...first.items];
    for (var n = 2; n <= first.pages; n += _parallelPages) {
      final last = math.min(n + _parallelPages - 1, first.pages);
      final batch = await Future.wait([
        for (var i = n; i <= last; i++) load(i),
      ]);
      items.addAll(batch.expand((p) => p.items));
    }
    return items;
  }

  @override
  Uri webPage(DomainTrackingEntry entry) => Uri.parse(
    'https://www.themoviedb.org/${entry.media.name}/${entry.mediaId}',
  );

  @override
  Set<TrackingList> get editableLists => const {.watchlist, .favorite, .rated};

  /// It refuses anything but half points.
  @override
  int get scoreStep => 5;

  @override
  Future<TitleLists> listsOf(
    DomainTrackingAccount account,
    TrackingMedia media,
    int mediaId,
  ) async =>
      toTitleLists(await TMDBProvider.getTitleState(account, media, mediaId));

  /// `rated` is false, or an object with the score.
  @visibleForTesting
  static TitleLists toTitleLists(Map<String, dynamic> json) {
    final score = switch (json['rated']) {
      {'value': final num value} => value.toDouble(),
      _ => null,
    };
    return (
      lists: {
        if (json['watchlist'] == true) TrackingList.watchlist,
        if (json['favorite'] == true) TrackingList.favorite,
        if (score != null) TrackingList.rated,
      },
      score: score,
    );
  }

  /// [TrackingList.rated] goes by the entry's score.
  @override
  Future<void> setOnList(
    DomainTrackingAccount account,
    DomainTrackingEntry entry,
    TrackingList list, {
    required bool on,
  }) => list == TrackingList.rated
      ? TMDBProvider.rate(account, entry, on ? entry.score : null)
      : TMDBProvider.setOnList(account, entry, list.name, on: on);
}
