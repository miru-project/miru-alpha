import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/utils/core/miru_directory.dart';

/// The directory picker returns a file: URI on desktop and a Storage Access
/// Framework tree URI on Android. Only the file: URI converts through
/// [Uri.toFilePath]; the tree URI's encoding maps onto the real folder path,
/// which is what the Go core writes to.
void main() {
  group('file URIs (desktop)', () {
    test('a linux file URI converts to a posix path', () {
      expect(
        directoryPickerUriToPath(Uri.parse('file:///home/user/Downloads')),
        '/home/user/Downloads',
      );
    });
  });

  group('content tree URIs (Android)', () {
    test('the reported tree decodes to the real folder', () {
      expect(
        directoryPickerUriToPath(
          Uri.parse(
            'content://com.android.externalstorage.documents'
            '/tree/primary%3ADownload%2FMiru',
          ),
        ),
        '/storage/emulated/0/Download/Miru',
      );
    });

    test('a volume-root tree has no relative part', () {
      expect(
        directoryPickerUriToPath(
          Uri.parse(
            'content://com.android.externalstorage.documents/tree/primary%3A',
          ),
        ),
        '/storage/emulated/0',
      );
    });

    test('a non-primary volume has no directly writable path', () {
      expect(
        directoryPickerUriToPath(
          Uri.parse(
            'content://com.android.externalstorage.documents'
            '/tree/1234-5678%3ADownload',
          ),
        ),
        isNull,
      );
    });

    test('a non-tree content URI is not a directory grant', () {
      expect(
        directoryPickerUriToPath(
          Uri.parse(
            'content://com.android.providers.downloads.documents/document/42',
          ),
        ),
        isNull,
      );
    });
  });

  group('other schemes', () {
    test('an http URI is not a directory', () {
      expect(
        directoryPickerUriToPath(Uri.parse('https://example.com/tree/primary')),
        isNull,
      );
    });
  });
}
