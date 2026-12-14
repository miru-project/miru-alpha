import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

Future<void> main() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await I18nStatic.warmUp();

  group('download unit labels', () {
    test('a video download count is labelled in episodes', () {
      // A video row counted in CHAPTERS read as a data mismatch: the row
      // is an episode list, and the chapters word belongs to the manga
      // and novel rows.
      expect(downloadUnitLabel(proto.DownloadCategory.video, 2), '2 episodes');
      expect(downloadUnitLabel(proto.DownloadCategory.video, 1), '1 episode');
    });

    test('a manga download count is labelled in chapters', () {
      expect(downloadUnitLabel(proto.DownloadCategory.manga, 2), '2 chapters');
      expect(downloadUnitLabel(proto.DownloadCategory.manga, 1), '1 chapter');
    });

    test('a novel download count is labelled in volumes', () {
      expect(downloadUnitLabel(proto.DownloadCategory.novel, 6), '6 volumes');
      expect(downloadUnitLabel(proto.DownloadCategory.novel, 1), '1 volume');
    });
  });
}
