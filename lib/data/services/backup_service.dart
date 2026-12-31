import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:miru_alpha/miru_core/grpc_client.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/utils/core/miru_directory.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:path/path.dart' as p;

/// What of a backup is restored.
typedef RestoreParts = ({
  bool library,
  bool history,
  bool sources,
  bool settings,
});

/// Backup files: the core builds and merges them, the pickers move them.
abstract final class BackupService {
  static const extension = 'mirubackup';

  static String fileName(DateTime now) =>
      'miru-${now.toIso8601String().substring(0, 10)}.$extension';

  static Future<void> _exporting = Future.value();

  /// Content of a new backup. One at a time: the core always writes it to the
  /// same file.
  static Future<Uint8List> export({required bool logins}) {
    final result = _exporting.then((_) async {
      final response = await MiruGrpcClient.backupClient.createBackup(
        proto.CreateBackupRequest(
          settingKeys: MiruSettings.backupKeys(logins: logins),
          includeLogins: logins,
        ),
      );
      final file = File(response.path);
      try {
        return await file.readAsBytes();
      } finally {
        await file.delete();
      }
    });
    _exporting = result.then((_) {}, onError: (_) {});
    return result;
  }

  /// False when the user closed the save dialog.
  static Future<bool> create({
    required bool logins,
    required String dialogTitle,
  }) async {
    final uri = await FilePicker.saveFile(
      dialogTitle: dialogTitle,
      fileName: fileName(DateTime.now()),
      bytes: await export(logins: logins),
    );
    return uri != null;
  }

  /// Path of the picked file, null when the user closed the dialog.
  static Future<String?> pick() async {
    // .any: Android knows no type for the extension
    final file = await FilePicker.pickFile(type: .any);
    if (file == null) return null;
    if (file.path case final path?) return path;
    // Android content uri: the core needs a real file
    final copy = File(
      p.join(MiruDirectory.getCacheDirectory, 'restore.$extension'),
    );
    await copy.writeAsBytes(await file.readAsBytes());
    return copy.path;
  }

  /// An empty [path] is the state saved before the last restore.
  static Future<proto.BackupInfo> inspect(String path) async {
    final response = await MiruGrpcClient.backupClient.inspectBackup(
      proto.InspectBackupRequest(path: path),
    );
    return response.info;
  }

  /// An empty [path] undoes the last restore.
  static Future<void> restore(
    String path, {
    required RestoreParts parts,
    required bool replace,
  }) => MiruGrpcClient.backupClient.restoreBackup(
    proto.RestoreBackupRequest(
      path: path,
      replace: replace,
      library: parts.library,
      history: parts.history,
      sources: parts.sources,
      settings: parts.settings,
      settingKeys: MiruSettings.backupKeys(logins: true),
    ),
  );
}
