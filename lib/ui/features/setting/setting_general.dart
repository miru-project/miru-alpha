import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/ui/features/setting/widget/general_setting_tiles.dart';
import 'package:miru_alpha/ui/features/setting/widget/setting_group.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_list.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_update_alert.dart';

/// Desktop General pane: the phone landing list's one-step rows.
class SettingGeneral extends HookConsumerWidget {
  const SettingGeneral({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scroll = useScrollController();
    return SettingsList(
      controller: scroll,
      children: [
        Column(
          children: [
            const SettingsUpdateAlert(),
            SettingGroup(children: [buildLanguageTile(ref)]),
          ],
        ),
        SettingGroup(
          title: 'settings.labels.content.name',
          children: [buildTmdbKeyTile(), buildNsfwTile(ref)],
        ),
        SettingGroup(
          title: 'settings.about.name',
          children: [
            buildCheckUpdateTile(ref, () => checkForUpdate(ref, scroll)),
            buildAutoUpdateTile(),
            buildLicensesTile(() {
              final router = GoRouter.of(context);
              // the page opens under the settings dialog
              if (ModalRoute.of(context) is PopupRoute) {
                Navigator.of(context).pop();
              }
              router.push('/license');
            }),
          ],
        ),
      ],
    );
  }
}
