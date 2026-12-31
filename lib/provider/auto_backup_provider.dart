import 'dart:async';
import 'dart:convert';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/data/services/auto_backup.dart';
import 'package:miru_alpha/data/services/backup_service.dart';
import 'package:miru_alpha/provider/backend_connection_provider.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

/// True while the last automatic backup failed.
final autoBackupProvider = NotifierProvider<AutoBackup, bool>(AutoBackup.new);

/// Makes the scheduled backups. Runs with the app: on launch, on return to it
/// and hourly while it is open.
class AutoBackup extends Notifier<bool> {
  Timer? _timer;
  bool _running = false;

  @override
  bool build() {
    ref.onDispose(() => _timer?.cancel());
    return false;
  }

  void start() {
    _timer ??= Timer.periodic(const Duration(hours: 1), (_) => check());
    check();
  }

  String get folder =>
      MiruSettings.getSettingSync<String>(SettingKey.autoBackupFolder);

  AutoBackupInterval get interval => AutoBackupInterval.parse(
    MiruSettings.getSettingSync<String>(SettingKey.autoBackupInterval),
  );

  void setInterval(AutoBackupInterval value) {
    MiruSettings.setSettingSync(SettingKey.autoBackupInterval, value.name);
    check();
  }

  /// Backs up when one is due. Failures are tried again on the next check.
  Future<void> check() async {
    await ref.read(backendConnectionProvider.future);
    final last = DateTime.tryParse(
      MiruSettings.getSettingSync<String>(SettingKey.autoBackupTime),
    );
    if (_running || folder.isEmpty || !interval.isDue(last, DateTime.now())) {
      return;
    }
    try {
      await _run(folder, _written);
    } catch (error, stack) {
      logger.warning('Automatic backup', error, stack);
      // once, not every hour
      if (!state) showSimpleToast('settings.backup.auto.failed'.i18n, 4);
      state = true;
    }
  }

  /// Makes the first backup in [folder]; it is kept only when that works.
  Future<void> useFolder(String folder) async {
    await _run(folder, const []);
    MiruSettings.setSettingSync(SettingKey.autoBackupFolder, folder);
  }

  List<String> get _written {
    try {
      return (jsonDecode(
        MiruSettings.getSettingSync<String>(SettingKey.autoBackupFiles),
      ) as List).cast<String>();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _run(String folder, List<String> written) async {
    _running = true;
    try {
      final bytes = await BackupService.export(logins: false);
      final now = DateTime.now();
      final path = await AutoBackupFiles.write(folder, bytes, now);
      final left = await AutoBackupFiles.prune([...written, path]);
      final time = now.toIso8601String();
      MiruSettings.setSettingSync(SettingKey.autoBackupFiles, jsonEncode(left));
      MiruSettings.setSettingSync(SettingKey.autoBackupTime, time);
      MiruSettings.setSettingSync(SettingKey.lastBackup, time);
      state = false;
    } finally {
      _running = false;
    }
  }
}
