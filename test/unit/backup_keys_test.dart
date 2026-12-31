import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

void main() {
  const secrets = {
    SettingKey.aniListToken,
    SettingKey.tmdbKey,
    SettingKey.proxy,
    SettingKey.proxyList,
    'anilist_token',
    'tmdb_session_id',
  };

  test('logins are in a backup only when asked for', () {
    final plain = MiruSettings.backupKeys(logins: false);
    expect(plain.intersection(secrets), isEmpty);
    expect(plain, contains(SettingKey.theme));
    expect(MiruSettings.backupKeys(logins: true).containsAll(secrets), isTrue);
  });

  test('settings of this device never are', () {
    expect(
      MiruSettings.backupKeys(logins: true).intersection({
        SettingKey.downloadPath,
        SettingKey.windowSize,
        SettingKey.lastBackup,
        SettingKey.autoBackupFolder,
        SettingKey.autoBackupFiles,
      }),
      isEmpty,
    );
  });
}
