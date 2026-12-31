import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/data/services/auto_backup.dart';
import 'package:miru_alpha/provider/auto_backup_provider.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/ui/features/setting/view_models/backup_view_model.dart';
import 'package:miru_alpha/ui/features/setting/widget/backup_restore_dialog.dart';
import 'package:miru_alpha/ui/features/setting/widget/backup_sheets.dart';
import 'package:miru_alpha/ui/features/setting/widget/setting_base_tile.dart';
import 'package:miru_alpha/ui/features/setting/widget/setting_group.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_list.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_radios_tile.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_toggle_tile.dart';
import 'package:miru_alpha/utils/core/date_format.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/store/settings_revision_provider.dart';

class SettingBackup extends HookConsumerWidget {
  const SettingBackup({super.key, this.isMobileLayout = false});

  final bool isMobileLayout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(settingsRevisionProvider);
    final (:busy, :undoTime) = ref.watch(backupViewModelProvider);
    final model = ref.read(backupViewModelProvider.notifier);
    final autoFailed = ref.watch(autoBackupProvider);
    final auto = ref.read(autoBackupProvider.notifier);
    // off on every visit, never remembered
    final logins = useState(false);
    final last = tryFormatTimeAgo(
      MiruSettings.getSetting<String>(SettingKey.lastBackup) ?? '',
    );

    Future<void> guard(String fallback, Future<void> Function() work) async {
      try {
        await work();
      } catch (error, stack) {
        logger.warning('Backup page', error, stack);
        showSimpleToast(backupErrorKey(error, fallback: fallback).i18n, 4);
      }
    }

    Future<void> create({required bool logins}) =>
        guard('settings.backup.failed_create', () async {
          final saved = await model.create(
            logins: logins,
            dialogTitle: 'settings.backup.save_title'.i18n,
          );
          if (saved) showSimpleToast('settings.backup.saved'.i18n);
        });

    Future<void> restore() async {
      ({String path, RestoreChoice choice})? picked;
      await guard('settings.backup.failed_read', () async {
        final file = await model.pick();
        if (file == null || !context.mounted) return;
        final choice = await showRestoreDialog(context, file.info);
        if (choice != null) picked = (path: file.path, choice: choice);
      });
      if (picked case (:final path, :final choice)) {
        await guard('settings.backup.failed_restore', () async {
          await model.restore(
            path,
            parts: choice.parts,
            replace: choice.replace,
          );
          showSimpleToast('settings.backup.restored'.i18n);
        });
      }
    }

    Future<void> undo(DateTime time) async {
      if (!await confirmUndoRestore(context, time)) return;
      await guard('settings.backup.failed_restore', () async {
        await model.undo();
        showSimpleToast('settings.backup.undone'.i18n);
      });
    }

    FTile action({
      required String key,
      required IconData icon,
      required VoidCallback onPress,
      String? subtitle,
      Widget? details,
    }) => FTile(
      enabled: !busy,
      prefix: Icon(icon),
      title: Text('settings.backup.$key.name'.i18n),
      subtitle: subtitle == null ? null : SettingDescription(subtitle),
      details: details,
      suffix: isMobileLayout ? const Icon(FLucideIcons.chevronRight) : null,
      onPress: onPress,
    );

    final lastBackup = last == null
        ? null
        : 'settings.backup.last'.fill({'time': last});

    // phone: rows, their choices in bottom sheets; desktop: all on the page
    final backUp = isMobileLayout
        ? [
            SettingGroup(
              children: [
                action(
                  key: 'create',
                  icon: FLucideIcons.save,
                  subtitle:
                      lastBackup ?? 'settings.backup.create.information'.i18n,
                  onPress: () async {
                    final logins = await showCreateBackupSheet(context);
                    if (logins != null) await create(logins: logins);
                  },
                ),
                action(
                  key: 'auto',
                  icon: FLucideIcons.calendarClock,
                  subtitle: autoFailed
                      ? 'settings.backup.auto.failed'.i18n
                      : auto.interval != .off && auto.folder.isEmpty
                      ? 'settings.backup.auto.no_folder'.i18n
                      : null,
                  details: Text(
                    'settings.backup.auto.${auto.interval.name}'.i18n,
                  ),
                  onPress: () => showAutoBackupSheet(context),
                ),
              ],
            ),
          ]
        : [
            FTileGroup(
              description: Text('settings.backup.contents'.i18n),
              children: [
                SettingsToggleTile(
                  icon: FLucideIcons.keyRound,
                  enabled: !busy,
                  title: 'settings.backup.logins.name',
                  subtitle: 'settings.backup.logins.information',
                  value: logins.value,
                  onChanged: (value) => logins.value = value,
                ),
                action(
                  key: 'create',
                  icon: FLucideIcons.save,
                  subtitle:
                      lastBackup ?? 'settings.backup.create.information'.i18n,
                  onPress: () => create(logins: logins.value),
                ),
              ],
            ),
            FTileGroup(
              description: Text('settings.backup.auto.contents'.i18n),
              children: [
                SettingsRadiosTile.detailed(
                  icon: FLucideIcons.calendarClock,
                  title: 'settings.backup.auto.name',
                  subtitle: null,
                  value: auto.interval.name,
                  entry: [
                    for (final option in AutoBackupInterval.values)
                      RadioTileEntry(
                        value: option.name,
                        title: 'settings.backup.auto.${option.name}',
                      ),
                  ],
                  onChanged: (value) =>
                      selectAutoBackup(auto, AutoBackupInterval.parse(value)),
                ),
                if (auto.interval != .off) const AutoBackupFolderTile(),
              ],
            ),
          ];

    return SettingsList(
      isMobileLayout: isMobileLayout,
      children: [
        ...backUp,
        SettingGroup(
          children: [
            action(
              key: 'restore',
              icon: FLucideIcons.folderOpen,
              subtitle: 'settings.backup.restore.information'.i18n,
              onPress: restore,
            ),
            if (undoTime != null)
              action(
                key: 'undo',
                icon: FLucideIcons.undo2,
                subtitle: 'settings.backup.undo.information'.fill({
                  'time': formatShortDate(undoTime.toIso8601String()),
                }),
                onPress: () => undo(undoTime),
              ),
          ],
        ),
      ],
    );
  }
}
