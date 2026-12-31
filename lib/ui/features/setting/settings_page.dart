import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:miru_alpha/model/setting_items.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/setting/views/desktop_settings_view.dart';
import 'package:miru_alpha/ui/features/setting/views/mobile_section_view.dart';
import 'package:miru_alpha/ui/features/setting/views/tablet_settings_view.dart';
import 'package:miru_alpha/utils/core/device_util.dart';

/// `/settings/general[/<name>]`: the phone's list or section, a tablet's both;
/// on desktop the
/// deep-link twin of the settings dialog.
class SettingPage extends StatelessWidget {
  const SettingPage({super.key, required this.selected});
  final SideBarName selected;

  @override
  Widget build(BuildContext context) => PlatformWidget(
    mobileWidget: DeviceUtil.isTwoPane(context)
        ? TabletSettingsView(initial: selected)
        : MobileSectionView(name: selected),
    desktopWidget: MiruScaffold.desktop(
      desktopBody: DesktopSettingsView(
        selected: selected,
        onSelect: (name) => context.go(
          name == .general
              ? '/settings/general'
              : '/settings/general/${name.name}',
        ),
      ),
    ),
  );
}
