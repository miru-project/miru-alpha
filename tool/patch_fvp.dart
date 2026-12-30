// Official fvp from pub.dev + patches/fvp-<version>.patch -> third_party/fvp.
// Runs before `flutter pub get`: dart: libraries only.
//
//   dart tool/patch_fvp.dart [--force]
//
// New fvp version: change [version] and [sha256], refresh the patch, run it.
import 'dart:io';

const version = '0.41.0';

/// pub.dev archive, same value pubspec.lock would pin
const sha256 =
    'b39b13732d789eb6d00b35a1bbd862b2ab51076869316617a60f163a87891a5c';

Future<void> main(List<String> args) async {
  final root = File.fromUri(Platform.script).parent.parent.path;
  final target = Directory('$root/third_party/fvp');
  final patch = File('$root/patches/fvp-$version.patch');
  // what third_party/fvp was built from
  final stamp = File('${target.path}/.miru_patch');
  final wanted = '$sha256\n${patch.readAsStringSync()}';

  if (!args.contains('--force') &&
      stamp.existsSync() &&
      stamp.readAsStringSync() == wanted) {
    stdout.writeln('fvp $version: already patched');
    return;
  }

  final work = Directory('$root/third_party/.fvp_tmp');
  if (work.existsSync()) work.deleteSync(recursive: true);
  work.createSync(recursive: true);
  try {
    // pub checks the download against the hash pub.dev lists
    await _run(Platform.resolvedExecutable, [
      'pub',
      'unpack',
      'fvp:$version',
      '--no-resolve',
      '--output=${work.path}',
    ]);
    _checkHash();
    final fresh = Directory('${work.path}/fvp-$version');
    // a repo of its own: inside Miru's, git skips paths it does not track
    await _run('git', [
      'init',
      '--quiet',
      '--template=',
    ], workingDirectory: fresh.path);
    await _run('git', [
      '-c',
      'core.autocrlf=false',
      'apply',
      '--whitespace=nowarn',
      patch.absolute.path,
    ], workingDirectory: fresh.path);
    Directory('${fresh.path}/.git').deleteSync(recursive: true);
    if (!File('${fresh.path}/lib/src/user_shader_gl.h').existsSync()) {
      throw 'the patch changed nothing';
    }
    File('${fresh.path}/.miru_patch').writeAsStringSync(wanted);
    if (target.existsSync()) target.deleteSync(recursive: true);
    fresh.renameSync(target.path);
    stdout.writeln('fvp $version: patched into third_party/fvp');
  } catch (e) {
    stderr.writeln('fvp $version: $e');
    exitCode = 1;
  } finally {
    if (work.existsSync()) work.deleteSync(recursive: true);
  }
}

/// The hash pub stored for the archive it just used.
void _checkHash() {
  final env = Platform.environment;
  final cache =
      env['PUB_CACHE'] ??
      (Platform.isWindows
          ? '${env['LOCALAPPDATA']}/Pub/Cache'
          : '${env['HOME']}/.pub-cache');
  final file = File('$cache/hosted-hashes/pub.dev/fvp-$version.sha256');
  final got = file.existsSync() ? file.readAsStringSync().trim() : 'none';
  if (got != sha256) throw 'archive hash is $got, expected $sha256';
}

Future<void> _run(
  String command,
  List<String> args, {
  String? workingDirectory,
}) async {
  final result = await Process.run(
    command,
    args,
    workingDirectory: workingDirectory,
  );
  if (result.exitCode != 0) {
    throw '$command ${args.first} failed\n${result.stdout}${result.stderr}';
  }
}
