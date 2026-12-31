import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/model/setting_items.dart';
import 'package:miru_alpha/ui/features/main_page/desktop_sidebar.dart'
    show SafeFSidebar;
import 'package:miru_alpha/ui/features/setting/setting_appearance.dart';
import 'package:miru_alpha/ui/features/setting/setting_backup.dart';
import 'package:miru_alpha/ui/features/setting/setting_developer.dart';
import 'package:miru_alpha/ui/features/setting/setting_download.dart';
import 'package:miru_alpha/ui/features/setting/setting_extension.dart';
import 'package:miru_alpha/ui/features/setting/setting_general.dart';
import 'package:miru_alpha/ui/features/setting/setting_log.dart';
import 'package:miru_alpha/ui/features/setting/setting_network.dart';
import 'package:miru_alpha/ui/features/setting/setting_player.dart';
import 'package:miru_alpha/ui/features/setting/setting_proxy.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_list.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_sections.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Settings on desktop: the phone's list as a nav, its page beside it. Shown
/// by the dialog and by the `/settings/general/<name>` routes.
class DesktopSettingsView extends StatelessWidget {
  const DesktopSettingsView({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final SideBarName selected;
  final ValueChanged<SideBarName> onSelect;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: .stretch,
    children: [
      SafeFSidebar(
        width: 212,
        children: [
          for (final (label, names) in settingsNavGroups)
            FSidebarGroup(
              label: label == null ? null : Text(label.i18n),
              children: [
                for (final name in names)
                  FSidebarItem(
                    // forui's base fill is the page colour, a dark slab on
                    // the dialog's card surface
                    style: .delta(
                      backgroundColor:
                          FVariantsValueDelta<
                            FTappableVariantConstraint,
                            FTappableVariant,
                            Color,
                            Delta
                          >.delta([
                            FVariantValueDeltaOperation.base(
                              const Color(0x00000000),
                            ),
                          ]),
                    ),
                    selected: selected == name,
                    icon: Icon(name.icon),
                    label: Text(name.title.i18n),
                    onPress: () => onSelect(name),
                  ),
              ],
            ),
        ],
      ),
      Container(width: 1, color: context.theme.colors.border),
      // keyed: each section opens at its top
      Expanded(
        child: SettingsSectionBody(key: ValueKey(selected), name: selected),
      ),
    ],
  );
}

/// One section's pane under its name.
class SettingsSectionBody extends StatelessWidget {
  const SettingsSectionBody({super.key, required this.name});

  final SideBarName name;

  /// Tiles past this put label and control too far apart to pair up.
  static const double _maxWidth = 760;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _maxWidth),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              SettingsList.desktopInset,
              20,
              SettingsList.desktopInset,
              12,
            ),
            child: Text(
              name.title.i18n,
              style: context.theme.typography.body.xl.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: switch (name) {
              .general => const SettingGeneral(),
              .appearance => const SettingAppearance(),
              .extension => const SettingExtension(),
              .backup => const SettingBackup(),
              .player => const SettingPlayer(),
              .download => const SettingDownload(),
              .proxy => const SettingProxy(),
              .network => const SettingNetwork(),
              .advanced => const SettingLog(),
              .developer => const SettingDeveloper(),
            },
          ),
        ],
      ),
    ),
  );
}
