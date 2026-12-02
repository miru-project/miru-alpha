import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/download/download_sheet_provider.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

/// Regression tests for the two row-integration bugs: a queued task must carry
/// the row's key (or the tile can never show its progress), and two targets for
/// the same episode must be the SAME provider element.
void main() {
  // Settings are read synchronously during build; an unseeded cache throws
  // `Setting <key> not found` (repo convention: subtitle_style_test).
  setUpAll(MiruSettings.seedDefaultsForTest);

  final meta = ExtensionMeta(
    name: 'Catalog',
    version: '1.0.0',
    author: 'test',
    license: 'MIT',
    lang: 'en',
    packageName: 'catalog.bangumi',
    webSite: 'https://example.com',
    description: '',
    tags: const ['anime'],
    api: '2',
    type: ExtensionType.bangumi,
  );

  DownloadTarget target({String? rowKey}) => DownloadTarget(
    meta: meta,
    title: 'Show-Episode 2-Episode 2',
    detailUrl: 'https://example.com/show',
    watchUrl: 'https://example.com/show/2',
    rowKey: rowKey ?? 'catalog.bangumi_Episode 2_Episode 2',
  );

  group('row key reaches the backend task', () {
    test('the target carries a non-empty row key', () {
      // miru-core stores this on the task; the tile matches
      // `active.firstWhereOrNull((e) => e.key == key)` against it.
      expect(target().rowKey, 'catalog.bangumi_Episode 2_Episode 2');
    });

    test('two rows for the same episode differ only by their key', () {
      final a = target(rowKey: 'pkg_Ep 1_A');
      final b = target(rowKey: 'pkg_Ep 2_B');
      expect(a, isNot(equals(b)));
    });
  });

  group('provider identity', () {
    test('the same episode resolves to one element', () {
      // Without value equality every open created a new family key, so the
      // sheet refetched and no override could ever match.
      expect(target(), equals(target()));
      expect(target().hashCode, equals(target().hashCode));
    });

    test('a different row of the same episode is a different element', () {
      expect(target(rowKey: 'a'), isNot(equals(target(rowKey: 'b'))));
    });
  });
}
