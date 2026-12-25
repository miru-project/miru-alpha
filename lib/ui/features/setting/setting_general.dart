import 'package:material_ui/material_ui.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/provider/app_update_provider.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/setting/widget/general_setting_tiles.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_update_alert.dart';

/// Desktop General pane; mobile spreads the same tiles over the landing list.
class SettingGeneral extends ConsumerWidget {
  const SettingGeneral({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      // last tile clear of the pane's floor
      padding: const .only(bottom: 40),
      children: [
        const SettingsUpdateAlert(),
        SettingGroup(
          title: 'settings.labels.content.name',
          children: [
            buildTmdbKeyTile(),
            buildLanguageTile(ref),
            buildNsfwTile(ref),
          ],
        ),
        SettingGroup(
          title: 'settings.labels.appearance.name',
          children: buildAppearanceTiles(context, ref),
        ),
        SettingGroup(
          title: 'settings.labels.others.name',
          children: [
            buildAutoUpdateTile(),
            // manual check: the automatic one runs at launch only
            SettingPressTile(
              title: 'settings.update.check_now',
              subtitle: 'settings.update.check_now_information',
              prefix: const Icon(FLucideIcons.refreshCw),
              onPress: () => ref.read(appUpdateProvider.notifier).checkNow(),
            ),
            buildPageNumberTile(),
          ],
        ),
      ],
    );
  }
}
