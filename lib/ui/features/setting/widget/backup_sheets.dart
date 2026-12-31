import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/data/services/auto_backup.dart';
import 'package:miru_alpha/provider/auto_backup_provider.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/ui/core/widget/wheel_sheet.dart';
import 'package:miru_alpha/ui/features/setting/widget/setting_base_tile.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_toggle_tile.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/utils/core/pick_directory.dart';
import 'package:miru_alpha/utils/store/settings_revision_provider.dart';

/// A sheet over the whole app, navigation bar included, as tall as its content.
Future<T?> showBackupSheet<T>(BuildContext context, WidgetBuilder builder) {
  final theme = context.theme;
  return showFSheet<T>(
    context: context,
    side: .btt,
    useRootNavigator: true,
    mainAxisMaxRatio: null,
    builder: (context) => FTheme(
      data: theme,
      child: Builder(builder: builder),
    ),
  );
}

/// Tiles on a sheet: the sheet already has the colour of a card.
FTileGroupStyleDelta sheetTileStyle(BuildContext context) {
  final theme = context.theme;
  return .delta(
    decoration: DecorationDelta.boxDelta(
      color: theme.colors.background,
      borderRadius: theme.style.borderRadius.md,
      border: Border.all(color: theme.colors.border),
    ),
  );
}

/// Whether to include logins; null when closed without the button.
Future<bool?> showCreateBackupSheet(BuildContext context) =>
    showBackupSheet<bool>(context, (_) => const _CreateSheet());

class _CreateSheet extends HookWidget {
  const _CreateSheet();

  @override
  Widget build(BuildContext context) {
    // off every time, never remembered
    final logins = useState(false);
    return WheelSheetFrame(
      title: 'settings.backup.create.name'.i18n,
      subtitle: 'settings.backup.create.information'.i18n,
      action: 'settings.backup.create.action'.i18n,
      onAction: () => Navigator.of(context).pop(logins.value),
      gap: 8,
      child: FTileGroup(
        style: sheetTileStyle(context),
        description: Text('settings.backup.contents'.i18n),
        children: [
          SettingsToggleTile(
            isMobileLayout: true,
            icon: FLucideIcons.keyRound,
            title: 'settings.backup.logins.name',
            subtitle: 'settings.backup.logins.information',
            value: logins.value,
            onChanged: (value) => logins.value = value,
          ),
        ],
      ),
    );
  }
}

/// How often, and where to. Applies at once.
Future<void> showAutoBackupSheet(BuildContext context) =>
    showBackupSheet<void>(context, (_) => const _AutoSheet());

class _AutoSheet extends ConsumerWidget {
  const _AutoSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(settingsRevisionProvider);
    final auto = ref.read(autoBackupProvider.notifier);
    final on = auto.interval != .off;
    return WheelSheetFrame(
      title: 'settings.backup.auto.name'.i18n,
      subtitle: 'settings.backup.auto.contents'.i18n,
      // the one step left before anything is saved
      action: on && auto.folder.isEmpty
          ? 'settings.backup.auto.choose'.i18n
          : null,
      onAction: () => pickAutoBackupFolder(auto),
      gap: 8,
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        spacing: 16,
        children: [
          FSelectTileGroup<AutoBackupInterval>(
            style: sheetTileStyle(context),
            control: .managedRadio(
              initial: auto.interval,
              onChange: (value) => selectAutoBackup(auto, value.first),
            ),
            children: [
              for (final option in AutoBackupInterval.values)
                FSelectTile(
                  value: option,
                  title: Text('settings.backup.auto.${option.name}'.i18n),
                ),
            ],
          ),
          if (on && auto.folder.isNotEmpty)
            FTileGroup(
              style: sheetTileStyle(context),
              children: const [AutoBackupFolderTile()],
            ),
        ],
      ),
    );
  }
}

/// The folder, or what is wrong with it. A tap picks another.
class AutoBackupFolderTile extends ConsumerWidget with FTileMixin {
  const AutoBackupFolderTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(settingsRevisionProvider);
    final failed = ref.watch(autoBackupProvider);
    final auto = ref.read(autoBackupProvider.notifier);
    return FTile(
      prefix: const Icon(FLucideIcons.folder),
      title: Text('settings.backup.auto.folder'.i18n),
      subtitle: SettingDescription(
        failed
            ? 'settings.backup.auto.failed'.i18n
            : auto.folder.isEmpty
            ? 'settings.backup.auto.no_folder'.i18n
            : auto.folder,
      ),
      suffix: const Icon(FLucideIcons.chevronRight),
      onPress: () => pickAutoBackupFolder(auto),
    );
  }
}

/// A schedule is no use without a folder: asks for it right away.
Future<void> selectAutoBackup(AutoBackup auto, AutoBackupInterval value) async {
  auto.setInterval(value);
  if (value != .off && auto.folder.isEmpty) await pickAutoBackupFolder(auto);
}

/// The first backup is made at once: it shows whether the folder works.
Future<void> pickAutoBackupFolder(AutoBackup auto) async {
  final path = await pickDirectoryPath(auto.folder);
  if (path == null) return;
  try {
    await auto.useFolder(path);
    showSimpleToast('settings.backup.saved'.i18n);
  } catch (error, stack) {
    logger.warning('Backup folder', error, stack);
    showSimpleToast('settings.backup.auto.not_writable'.i18n, 5);
  }
}
