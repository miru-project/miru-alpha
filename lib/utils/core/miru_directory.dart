import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

/// Converts a directory-picker [Uri] to a filesystem path the Go core can
/// write to.
///
/// On desktop the picker returns a `file:` URI and [Uri.toFilePath] converts
/// it. On Android it returns a Storage Access Framework tree URI
/// (`content://…/tree/primary%3ADownload%2FMiru`) — that has no file path,
/// but its encoding maps 1:1 onto the real folder
/// (`primary:Download/Miru` → `/storage/emulated/0/Download/Miru`), which the
/// core's plain file I/O can use. Returns null when the tree cannot be
/// decoded (a documents-provider tree outside the primary volume has no
/// directly writable path).
String? directoryPickerUriToPath(Uri uri) {
  if (uri.scheme == 'file') return uri.toFilePath(windows: Platform.isWindows);
  if (uri.scheme != 'content') return null;
  final segments = uri.pathSegments;
  final treeIndex = segments.indexOf('tree');
  if (treeIndex < 0 || treeIndex + 1 >= segments.length) return null;
  // The tree id is "primary:Download/Miru" (URI-decoded): volume prefix, then
  // the folder path relative to that volume's root.
  final tree = Uri.decodeComponent(segments[treeIndex + 1]);
  final separator = tree.indexOf(':');
  final volume = separator < 0 ? tree : tree.substring(0, separator);
  final relative = separator < 0 ? '' : tree.substring(separator + 1);
  const volumeRoots = {'primary': '/storage/emulated/0'};
  final root = volumeRoots[volume];
  if (root == null) return null;
  final decoded = relative.isEmpty
      ? root
      : path.join(root, relative.split('/').map(Uri.decodeComponent).join('/'));
  return decoded;
}

class MiruDirectory {
  static late final Directory _appDocDir;
  static late final Directory _appSupportDir;
  static late final Directory _cacheDir;
  static late final Directory _mirDonwloadDir;

  static Future<void> ensureInitialized() async {
    _appDocDir = await getApplicationDocumentsDirectory();
    _appSupportDir = await getApplicationSupportDirectory();
    _cacheDir = await getTemporaryDirectory();
    _mirDonwloadDir = await getDownloadsDirectory() ?? _cacheDir;
  }

  static Future<String> getTempDownloadDirectory() async {
    Directory tempDir;
    if (Platform.isAndroid) {
      // Use internal storage (application support directory) for Android temporary downloads
      tempDir = Directory(path.join(_appSupportDir.path, 'temp_downloads'));
    } else {
      // Use system temp folder for Windows and Linux
      tempDir = Directory(path.join(_cacheDir.path, 'miru_temp_downloads'));
    }

    if (!await tempDir.exists()) {
      await tempDir.create(recursive: true);
    }
    return tempDir.path;
  }

  // static Future<bool> _requestMediaPermissions() async {
  //   if (!Platform.isAndroid) return true;

  //   // For Android 13+ (API level 33+)
  //   if (await Permission.photos.request().isGranted &&
  //       await Permission.videos.request().isGranted) {
  //     return true;
  //   }

  //   // For Android 10-12 (API level 29-32)
  //   if (await Permission.storage.request().isGranted) {
  //     return true;
  //   }

  //   return false;
  // }

  // static Future<bool> requestMediaAccess(MediaType type) async {
  //   if (!Platform.isAndroid) return true;

  //   switch (type) {
  //     case MediaType.images:
  //       return await Permission.photos.request().isGranted;
  //     case MediaType.videos:
  //       return await Permission.videos.request().isGranted;
  //     case MediaType.audio:
  //       return await Permission.audio.request().isGranted;
  //     case MediaType.all:
  //       final photos = await Permission.photos.request().isGranted;
  //       final videos = await Permission.videos.request().isGranted;
  //       final audio = await Permission.audio.request().isGranted;
  //       return photos && videos && audio;
  //   }
  // }
  static String get appSupportDirectory => _miruDir(_appSupportDir);

  static String get getDirectory => _miruDir(_appDocDir);

  static String get getCacheDirectory => _miruDir(_cacheDir);

  static String get getDownloadDirectory => _miruDir(_mirDonwloadDir);

  static String _miruDir(Directory directory) {
    try {
      final dir = path.join(directory.path, 'miru');
      Directory(dir).createSync(recursive: true);
      return dir;
    } catch (e) {
      final dir = path.join(path.dirname(_appSupportDir.path), 'miru');
      Directory(dir).createSync(recursive: true);
      return dir;
    }
  }
}

enum MediaType { images, videos, audio, all }
