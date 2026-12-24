import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/utils/watch/history_label.dart';

void main() {
  String? number(String name) => historyEpisodeNumber(
    History(
      package: 'p',
      url: 'u',
      detailUrl: 'd',
      type: 'bangumi',
      episodeGroupId: 0,
      episodeId: 40,
      title: 'Title 86',
      episodeTitle: name,
      progress: 0,
      totalProgress: 0,
      date: DateTime(2026),
    ),
  );

  test('historyEpisodeNumber', () {
    const cases = {
      '12': '12',
      '12.5': '12.5',
      '0': '0',
      'Chapter 289': '289',
      'Vol.1 Ch.2': '2',
      'Ch10': '10',
      'Volume 2': '2',
      'Ep 1: Release: 2026/10/01 15:00 GMT': '1',
      'Episode 3 - 24 Hours': '3',
      '第01集': '1',
      'Watch Show S01E18 Fujin 1080p WEB-DL AAC2.0 H.264': '18',
      '[Group] Show S2 - 07 [1080p][HEVC]': '7',
      '[Group] Title [05v2][1080p]': '5',
      // No number of its own: never a resolution, year or index.
      'Watch Show 1080p H.264': null,
      'Epilogue': null,
      'March 5': null,
      '': null,
    };
    cases.forEach((name, n) => expect(number(name), n, reason: name));
  });
}
