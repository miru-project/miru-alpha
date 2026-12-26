import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/provider/dev_tool_provider.dart';
import 'package:miru_alpha/ui/features/setting/widget/setting_group.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_list.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_toggle_tile.dart';

/// Desktop: the tools dock under the window; the phone has a page for them.
class SettingDeveloper extends ConsumerWidget {
  const SettingDeveloper({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => SettingsList(
    children: [
      SettingGroup(
        children: [
          SettingsToggleTile(
            icon: FLucideIcons.panelBottom,
            title: 'settings.landing.dev_tools_panel',
            subtitle: 'settings.landing.dev_tools_information',
            value: ref.watch(devToolProvider.select((s) => s.show)),
            onChanged: ref.read(devToolProvider.notifier).setShow,
          ),
        ],
      ),
    ],
  );
}
