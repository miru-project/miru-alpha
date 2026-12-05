import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

Future<void> main() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await I18nStatic.warmUp();

  group('download unit labels', () {
    test('a video download count is labelled in chapters', () {
      expect(downloadUnitLabel(proto.DownloadCategory.video, 2), '2 chapters');
      expect(downloadUnitLabel(proto.DownloadCategory.video, 1), '1 chapter');
    });

    test('a manga download count is labelled in chapters', () {
      expect(downloadUnitLabel(proto.DownloadCategory.manga, 2), '2 chapters');
    });
  });
}
