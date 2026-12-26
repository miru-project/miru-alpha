import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:miru_alpha/model/setting_items.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/setting/views/desktop_settings_view.dart';
import 'package:miru_alpha/ui/features/setting/views/mobile_section_view.dart';

/// `/settings/general[/<name>]`: the phone's list or section; on desktop the
/// deep-link twin of the settings dialog.
class SettingPage extends StatelessWidget {
  const SettingPage({super.key, required this.selected});
  final SideBarName selected;

  @override
  Widget build(BuildContext context) => PlatformWidget(
    mobileWidget: MobileSectionView(name: selected),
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
