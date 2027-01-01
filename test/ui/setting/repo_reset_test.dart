import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/ui/features/setting/widget/repo_reset_tile.dart';

void main() {
  final other = RepoConfig(id: 1, name: 'ExampleA', link: 'https://a.b/i.json');
  final official = RepoConfig(
    id: 2,
    name: kDefaultRepoName,
    link: kDefaultRepoLink,
  );

  Future<List<String>> run(
    List<RepoConfig> repos, {
    bool failSet = false,
  }) async {
    final calls = <String>[];
    try {
      await resetRepos(
        repos,
        set: (link, name) async {
          if (failSet) throw Exception('offline');
          calls.add('set $link $name');
        },
        delete: (link) async => calls.add('delete $link'),
      );
    } catch (_) {}
    return calls;
  }

  const set = 'set $kDefaultRepoLink $kDefaultRepoName';

  test('adds the default first, then drops the others', () async {
    expect(await run([other]), [set, 'delete ${other.link}']);
  });

  test('never deletes the default', () async {
    expect(await run([other, official]), [set, 'delete ${other.link}']);
  });

  test('an empty list gets the default back', () async {
    expect(await run([]), [set]);
  });

  test('nothing is removed when the default cannot be added', () async {
    expect(await run([other], failSet: true), isEmpty);
  });

  test('only the untouched default counts as default', () {
    expect(isDefaultRepos([official]), isTrue);
    expect(isDefaultRepos([]), isFalse);
    expect(isDefaultRepos([other]), isFalse);
    expect(isDefaultRepos([official, other]), isFalse);
    expect(
      isDefaultRepos([
        RepoConfig(id: 3, name: 'Renamed', link: kDefaultRepoLink),
      ]),
      isFalse,
    );
  });
}
